part of '../vatio.dart';

/// Who wrote a message.
enum VatioRole {
  user,
  assistant,

  /// A role this SDK version does not know yet.
  other,
}

/// One message in a conversation, as the visitor sees it.
@immutable
class VatioMessage {
  const VatioMessage({
    required this.id,
    required this.role,
    required this.content,
    this.createdAt,
    this.isPending = false,
    this.attachments = const [],
    this.isMediaLabel = false,
    this.buttons = const [],
    this.cards = const [],
    this.buttonId,
    this.confirmation,
  });

  /// Server id. Negative while [isPending], because the server has not
  /// assigned one yet.
  final int id;
  final VatioRole role;

  /// Markdown, as the agent wrote it. Render it as untrusted text.
  final String content;
  final DateTime? createdAt;

  /// True for a message the visitor just sent that the server has not
  /// acknowledged yet. It is shown straight away so the question is on
  /// screen before the network answers.
  final bool isPending;

  /// The visitor's own files. While [isPending] their `url` is null.
  final List<VatioAttachment> attachments;

  /// [content] is only a stand-in ("Image", "Audio") for a message that was
  /// just a file: draw the attachment, not the word.
  final bool isMediaLabel;

  /// What the agent's reply puts under its text: one link (type `url`), or up
  /// to ten options to tap (type `reply`, [VatioButton.isReply]). [content]
  /// still names each one as the agent wrote it, for a client that draws none:
  /// to draw them, show [textWithoutButtons] and a button per entry under it,
  /// and send an option's tap with [VatioChat.tap].
  final List<VatioButton> buttons;

  /// Cards the reply shows, two to ten, to draw side by side. Each card's
  /// title is still a line of [content], which [textWithoutButtons] leaves
  /// out. Empty on every other message, and from a server that sends none.
  final List<VatioCard> cards;

  /// On the visitor's own message that was a tap ([VatioChat.tap]): the
  /// option's [VatioButton.id]. Null on every other message.
  final String? buttonId;

  /// A card asking the visitor to confirm what the agent is about to do for
  /// them, on the reply that asked for it; null on every other message. Only
  /// their tap answers it: [VatioChat.answerConfirmation].
  final VatioConfirmation? confirmation;

  bool get isFromVisitor => role == VatioRole.user;

  /// [content] without what its buttons and cards draw, for the text above
  /// them: a button's link (a link on a line of its own takes the line with
  /// it, one inside a sentence leaves its words), and the lines that name an
  /// option or a card. How Vatio takes them out of a WhatsApp message.
  String get textWithoutButtons {
    final linked =
        buttons.where((button) => button._isLink).fold(content, (text, button) => _withoutLink(text, button.url));
    final titles = {
      for (final title in [
        for (final button in buttons)
          if (button.isReply) button.title,
        for (final card in cards) card.title,
      ])
        if (title.trim().isNotEmpty) _plainLine(title),
    };
    if (titles.isEmpty) return linked;
    return linked
        .split('\n')
        .where((line) {
          final plain = _plainLine(line);
          return plain.isEmpty || !titles.contains(plain);
        })
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  @override
  bool operator ==(Object other) =>
      other is VatioMessage &&
      other.id == id &&
      other.role == role &&
      other.content == content &&
      other.createdAt == createdAt &&
      other.isPending == isPending &&
      listEquals(other.attachments, attachments) &&
      other.isMediaLabel == isMediaLabel &&
      listEquals(other.buttons, buttons) &&
      listEquals(other.cards, cards) &&
      other.buttonId == buttonId &&
      other.confirmation == confirmation;

  @override
  int get hashCode => Object.hash(id, role, content, createdAt, isPending, Object.hashAll(attachments), isMediaLabel,
      Object.hashAll(buttons), Object.hashAll(cards), buttonId, confirmation);

  VatioMessage _with({String? content, bool? isMediaLabel, VatioConfirmation? confirmation}) => VatioMessage(
        id: id,
        role: role,
        content: content ?? this.content,
        createdAt: createdAt,
        isPending: isPending,
        attachments: attachments,
        isMediaLabel: isMediaLabel ?? this.isMediaLabel,
        buttons: buttons,
        cards: cards,
        buttonId: buttonId,
        confirmation: confirmation ?? this.confirmation,
      );

  @override
  String toString() => 'VatioMessage($id, ${role.name}${isPending ? ', pending' : ''}: $content)';
}

/// A button a reply puts under its text, or on one of its cards. [type] says
/// what it does:
///
/// - `url` opens [url].
/// - `reply` is an option a tool returned: [VatioChat.tap] sends it, as the
///   visitor saying [title], and the agent gets its [id] with it.
///
/// Skip a button whose type you do not know.
@immutable
class VatioButton {
  const VatioButton({this.type = 'url', required this.title, this.url = '', this.id, this.description});

  /// `url` or `reply`. Skip a button whose type you do not know.
  final String type;

  /// What the button says, in the visitor's language.
  final String title;

  /// Where it goes, for a `url` button. Empty for a `reply` button: it stays a
  /// [String] so that code written when every button was a link still builds.
  final String url;

  /// The option's id, for a `reply` button: what the agent gets with the tap.
  /// Null for a `url` button.
  final String? id;

  /// A line to draw under a `reply` button's [title], when the tool gave one.
  final String? description;

  /// An option to send with [VatioChat.tap]: a `reply` button, with its [id].
  bool get isReply => type == 'reply' && (id?.isNotEmpty ?? false);

  bool get _isLink => type == 'url' && RegExp(r'^https?://', caseSensitive: false).hasMatch(url);

  @override
  bool operator ==(Object other) =>
      other is VatioButton &&
      other.type == type &&
      other.title == title &&
      other.url == url &&
      other.id == id &&
      other.description == description;

  @override
  int get hashCode => Object.hash(type, title, url, id, description);

  @override
  String toString() => 'VatioButton($type: $title)';
}

/// A card a reply shows, from a tool: draw a message's [VatioMessage.cards]
/// side by side, each with its [image], [title], [text] and [button]. A card
/// without a picture is still a card.
@immutable
class VatioCard {
  const VatioCard({required this.title, this.text, this.image, this.button});

  final String title;

  /// A short text under the title; null when there is none.
  final String? text;

  /// The picture, an https URL; null when there is none.
  final Uri? image;

  /// A link to open or an option to tap ([VatioButton.isReply]); null when the
  /// card has none.
  final VatioButton? button;

  @override
  bool operator ==(Object other) =>
      other is VatioCard &&
      other.title == title &&
      other.text == text &&
      other.image == image &&
      other.button == button;

  @override
  int get hashCode => Object.hash(title, text, image, button);

  @override
  String toString() => 'VatioCard($title)';
}

/// What a [VatioConfirmation] is doing.
enum VatioConfirmationStatus {
  /// Waiting for the tap: draw Confirm and Cancel while
  /// [VatioConfirmation.expiresAt] is ahead.
  pending,

  /// Confirm was tapped and the call is out.
  confirming,

  /// Done. [VatioConfirmation.message] has the business's own words, when it
  /// gave any.
  confirmed,

  /// Confirm was tapped and it could not be done.
  failed,

  /// Cancel was tapped, or the agent called it off.
  cancelled,

  /// Nobody tapped it in time.
  expired,

  /// A status this SDK version does not know yet. Treat it as closed.
  other,
}

/// A card asking the visitor to confirm something the agent is about to do
/// for them (book, pay, cancel), from a tool that waits for their own yes.
/// Draw [text] with Confirm and Cancel while [isOpen], and its [status]
/// otherwise. Only the visitor's tap answers it, with
/// [VatioChat.answerConfirmation]: the agent cannot, and a "yes" typed in the
/// chat does not.
@immutable
class VatioConfirmation {
  const VatioConfirmation({
    required this.id,
    required this.status,
    required this.text,
    this.expiresAt,
    this.answeredAt,
    this.message,
  });

  final String id;
  final VatioConfirmationStatus status;

  /// What it will do, in the business's own words or the tool's.
  final String text;

  /// When it lapses unanswered; null when it does not.
  final DateTime? expiresAt;
  final DateTime? answeredAt;

  /// What came of it, in the business's own words, once
  /// [VatioConfirmationStatus.confirmed]; null otherwise. The agent's reply
  /// about it arrives as a message either way.
  final String? message;

  /// Still takes a tap: pending, and not past [expiresAt].
  bool get isOpen {
    final expiresAt = this.expiresAt;
    return status == VatioConfirmationStatus.pending && (expiresAt == null || expiresAt.isAfter(DateTime.now()));
  }

  @override
  bool operator ==(Object other) =>
      other is VatioConfirmation &&
      other.id == id &&
      other.status == status &&
      other.text == text &&
      other.expiresAt == expiresAt &&
      other.answeredAt == answeredAt &&
      other.message == message;

  @override
  int get hashCode => Object.hash(id, status, text, expiresAt, answeredAt, message);

  @override
  String toString() => 'VatioConfirmation($id, ${status.name}: $text)';
}

final _leftover = RegExp(r'^[\s\p{P}\p{S}]*$', unicode: true);

String _withoutLink(String text, String url) {
  final escaped = RegExp.escape(url);
  final markdown = RegExp(r'\[([^\]\n]*)\]\(' + escaped + r'\)');
  final lines = text.split('\n');
  final index = lines.indexWhere((line) => markdown.hasMatch(line) || line.contains(url));
  if (index == -1) return text;

  final line = lines[index];
  final match = markdown.firstMatch(line);
  String? kept;
  if (match != null) {
    final rest = line.replaceRange(match.start, match.end, '');
    kept = _leftover.hasMatch(rest) ? null : line.replaceRange(match.start, match.end, match.group(1)!);
  } else {
    final rest = line.replaceFirst(RegExp(escaped + r'\.?'), '');
    kept = _leftover.hasMatch(rest) ? null : rest;
  }
  if (kept == null) {
    lines.removeAt(index);
  } else {
    lines[index] = kept;
  }
  return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim();
}

// What a model puts before a line of a list anyway: "1.", "-", "•", "a)", an
// emoji.
final _mark = RegExp(r'^\s*(?:(?:[-*•·–—]|\d{1,2}[.)]|[a-z][.)])\s+|[\p{So}\uFE0F\u200D]+\s*)',
    caseSensitive: false, unicode: true);

// A line as Vatio compares it with an option's title: without a list's mark,
// bold or a closing period, in lower case.
String _plainLine(String text) => _compatible(text)
    .replaceAll(RegExp(r'\*\*|__|`'), '')
    .replaceFirst(_mark, '')
    .trim()
    .replaceFirst(RegExp(r'[\s.,;!]+$'), '')
    .replaceAll(RegExp(r' {2,}'), ' ')
    .toLowerCase();

// NFKC, as far as a line and a title need it to compare equal. Dart has no
// Unicode normalization and this package takes no dependency for one, so this
// folds what one of the two may carry and the other not: a non-breaking or
// other wide space, a full-width letter or digit, "…", and an accent written
// as a mark of its own after its letter (e + ´).
String _compatible(String text) {
  final runes = <int>[];
  for (final rune in text.replaceAll(_wideSpace, ' ').replaceAll('…', '...').runes) {
    final marks = _composed[rune];
    final at = marks == null || runes.isEmpty ? -1 : marks.$1.indexOf(String.fromCharCode(runes.last));
    if (marks != null && at >= 0) {
      runes.last = marks.$2.codeUnitAt(at);
    } else if (rune >= 0xFF01 && rune <= 0xFF5E) {
      runes.add(rune - 0xFEE0);
    } else {
      runes.add(rune);
    }
  }
  return String.fromCharCodes(runes);
}

// The spaces NFKC turns into a plain one.
final _wideSpace = RegExp('[\u00A0\u2000-\u200A\u202F\u205F\u3000]');

// Each combining accent, the letters it joins and the letters they make.
const _composed = {
  0x0300: ('AEIOUaeiou', 'ÀÈÌÒÙàèìòù'),
  0x0301: ('AEIOUYaeiouy', 'ÁÉÍÓÚÝáéíóúý'),
  0x0302: ('AEIOUaeiou', 'ÂÊÎÔÛâêîôû'),
  0x0303: ('ANOano', 'ÃÑÕãñõ'),
  0x0308: ('AEIOUaeiouy', 'ÄËÏÖÜäëïöüÿ'),
  0x030A: ('Aa', 'Åå'),
  0x0327: ('Cc', 'Çç'),
};

/// What a [VatioAttachment] is, for choosing how to draw it.
enum VatioAttachmentKind { image, audio, video, file }

/// A file on a message.
@immutable
class VatioAttachment {
  const VatioAttachment({
    required this.id,
    required this.filename,
    required this.contentType,
    required this.byteSize,
    required this.kind,
    this.url,
  });

  final int id;
  final String filename;
  final String contentType;
  final int byteSize;
  final VatioAttachmentKind kind;

  /// Absolute and signed; loads without the chat credential. Null while the
  /// message is pending.
  final Uri? url;

  @override
  bool operator ==(Object other) =>
      other is VatioAttachment &&
      other.id == id &&
      other.filename == filename &&
      other.contentType == contentType &&
      other.byteSize == byteSize &&
      other.kind == kind &&
      other.url == url;

  @override
  int get hashCode => Object.hash(id, filename, contentType, byteSize, kind, url);
}

/// A file to attach to [VatioChat.send]: an image (JPEG, PNG, WebP, GIF,
/// HEIC), a PDF, a text file, or audio (M4A, MP3, OGG, WAV, AAC, FLAC), up to
/// 8 MB. A voice note is transcribed, and the transcript becomes the
/// message's content.
@immutable
class VatioUpload {
  const VatioUpload({required this.bytes, required this.filename, required this.contentType});

  static const maxBytes = 8 * 1024 * 1024;

  final Uint8List bytes;
  final String filename;
  final String contentType;

  /// Reads a local file, taking its type from the extension -- a recorder's
  /// .m4a, a picked photo's path, a PDF from a file picker.
  static Future<VatioUpload> fromPath(String path, {String? contentType}) async {
    final filename = path.substring(path.lastIndexOf('/') + 1);
    return VatioUpload(
      bytes: await File(path).readAsBytes(),
      filename: filename,
      contentType: contentType ?? _contentTypeFor(filename),
    );
  }

  VatioAttachmentKind get kind => _kindOf(contentType);
}

/// How a reply is delivered. Fixed when a conversation starts.
enum VatioReplyStyle {
  /// One complete reply, sent the moment it is ready. The default.
  stream,

  /// Two or three short messages, each preceded by a typing indicator.
  paced,

  /// One complete reply and no typing events.
  instant,
}

/// The agent's public branding and the widget copy, set in the inbox's Web chat page.
@immutable
class VatioConfig {
  const VatioConfig._({
    required this.workspace,
    required this.environment,
    required this.agentName,
    required this.avatarUrl,
    required this.about,
    required this.accentColor,
    required this.title,
    required this.greeting,
    required this.suggestions,
    required this.locale,
  });

  final String workspace;
  final String environment;
  final String agentName;
  final Uri? avatarUrl;
  final String? about;

  /// `#RRGGBB`.
  final String? accentColor;
  final String? title;
  final String? greeting;
  final List<String> suggestions;

  /// `en`, `es` or `pt`: the language for your UI's own labels. The agent
  /// answers in whatever language the visitor writes.
  final String? locale;
}

/// A past conversation of this visitor, as returned by [Vatio.conversations].
@immutable
class VatioConversation {
  const VatioConversation._({
    required this.id,
    required this.title,
    required this.preview,
    required this.startedAt,
    required this.updatedAt,
    required String chatToken,
    required DateTime? expiresAt,
  })  : _chatToken = chatToken,
        _expiresAt = expiresAt;

  final int id;

  /// What the visitor opened with.
  final String title;

  /// The last thing said.
  final String preview;
  final DateTime? startedAt;
  final DateTime? updatedAt;

  final String _chatToken;
  final DateTime? _expiresAt;

  @override
  bool operator ==(Object other) => other is VatioConversation && other.id == id && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, updatedAt);
}

/// How the visitor rated a conversation.
enum VatioRating { good, neutral, bad }

/// A moment to ask the visitor how it went, offered by Vatio once per
/// conversation when a request looks resolved.
@immutable
class VatioFeedback {
  const VatioFeedback._({
    required this.agentName,
    required this.messageId,
    required this.question,
    required this.rating,
    required this.submittedAt,
    required this.dismissed,
  });

  /// The agent that answered, for "How did `name` do?".
  final String agentName;

  /// The reply the moment is attached to.
  final int messageId;

  /// The agent's own words to ask with, written for this conversation.
  /// Null when there are none; ask in your own words then.
  final String? question;

  /// Set once the visitor answered.
  final VatioRating? rating;
  final DateTime? submittedAt;
  final bool dismissed;

  /// Still waiting for the visitor: neither rated nor dismissed.
  bool get isOpen => rating == null && !dismissed;

  @override
  bool operator ==(Object other) =>
      other is VatioFeedback &&
      other.agentName == agentName &&
      other.messageId == messageId &&
      other.question == question &&
      other.rating == rating &&
      other.submittedAt == submittedAt &&
      other.dismissed == dismissed;

  @override
  int get hashCode => Object.hash(agentName, messageId, question, rating, submittedAt, dismissed);
}

/// Every failure: a machine-readable [code], a [message] and the HTTP
/// [status] when there was a response.
class VatioException implements Exception {
  const VatioException(this.code, this.message, {this.status});

  /// `origin_not_allowed`, `rate_limited`, `no_agent_deployed`,
  /// `blank_content`, `content_too_long`, … or `network_error` when the
  /// request never got an answer.
  final String code;
  final String message;
  final int? status;

  @override
  String toString() => 'VatioException($code): $message';
}

// Wire shapes. Not public -- the server's JSON is free to grow.

typedef _Json = Map<String, dynamic>;

/// Runs a parse, turning a payload of the wrong shape into a VatioException.
T _decode<T>(T Function() parse) {
  try {
    return parse();
  } on TypeError catch (error) {
    throw VatioException('invalid_response', 'unexpected response from Vatio: $error');
  }
}

List<_Json> _list(_Json json) => (json['data'] as List? ?? const []).cast<_Json>();

VatioMessage _messageFrom(_Json json) => VatioMessage(
      id: json['id'] as int,
      role: switch (json['role']) {
        'user' => VatioRole.user,
        'assistant' => VatioRole.assistant,
        _ => VatioRole.other,
      },
      content: json['content'] as String? ?? '',
      createdAt: _parseDate(json['occurred_at'] ?? json['created_at']),
      attachments: (json['attachments'] as List? ?? const []).cast<_Json>().map(_attachmentFrom).toList(),
      isMediaLabel: json['content_is_media_label'] as bool? ?? false,
      buttons: (json['buttons'] as List? ?? const []).map(_buttonFrom).nonNulls.toList(),
      cards: (json['cards'] as List? ?? const []).map(_cardFrom).nonNulls.toList(),
      buttonId: json['button_id'] is String ? json['button_id'] as String : null,
      confirmation: _confirmationFrom(json['confirmation']),
    );

// Null without an id, so a card of a shape this version cannot read leaves its
// message alone.
VatioConfirmation? _confirmationFrom(Object? raw) {
  if (raw is! _Json) return null;
  final id = raw['id'];
  if (id is! String) return null;
  return VatioConfirmation(
    id: id,
    status: VatioConfirmationStatus.values.asNameMap()[raw['status']] ?? VatioConfirmationStatus.other,
    text: raw['text'] as String? ?? '',
    expiresAt: _parseDate(raw['expires_at']),
    answeredAt: _parseDate(raw['answered_at']),
    message: raw['message'] as String?,
  );
}

// Null without a title, or without what its type acts on (a link's url, an
// option's id), so a button this version cannot use leaves its message or
// card alone. A type it does not know passes through, to be skipped.
VatioButton? _buttonFrom(Object? raw) {
  if (raw is! _Json) return null;
  final title = raw['title'];
  final type = raw['type'] is String ? raw['type'] as String : 'url';
  final url = raw['url'] is String ? raw['url'] as String : null;
  final id = raw['id'] is String ? raw['id'] as String : null;
  if (title is! String || (type == 'url' && url == null) || (type == 'reply' && (id == null || id.isEmpty))) {
    return null;
  }
  return VatioButton(
    type: type,
    title: title,
    url: url ?? '',
    id: id,
    description: raw['description'] is String ? raw['description'] as String : null,
  );
}

// Null without a title. A button it cannot read leaves the card without one.
VatioCard? _cardFrom(Object? raw) {
  if (raw is! _Json) return null;
  final title = raw['title'];
  if (title is! String || title.trim().isEmpty) return null;
  return VatioCard(
    title: title,
    text: raw['text'] is String ? raw['text'] as String : null,
    image: raw['image'] is String ? Uri.tryParse(raw['image'] as String) : null,
    button: _buttonFrom(raw['button']),
  );
}

VatioAttachment _attachmentFrom(_Json json) => VatioAttachment(
      id: json['id'] as int,
      filename: json['filename'] as String,
      contentType: json['content_type'] as String? ?? 'application/octet-stream',
      byteSize: json['byte_size'] as int? ?? 0,
      kind: VatioAttachmentKind.values.asNameMap()[json['kind']] ?? VatioAttachmentKind.file,
      url: json['url'] is String ? Uri.tryParse(json['url'] as String) : null,
    );

VatioFeedback? _feedbackFrom(Object? raw) {
  if (raw is! _Json) return null;
  return VatioFeedback._(
    agentName: raw['agent_name'] as String,
    messageId: raw['message_id'] as int,
    question: raw['question'] as String?,
    rating: VatioRating.values.asNameMap()[raw['rating']],
    submittedAt: _parseDate(raw['submitted_at']),
    dismissed: raw['dismissed'] as bool? ?? false,
  );
}

VatioConversation _conversationFrom(_Json json) => VatioConversation._(
      id: json['chat_id'] as int,
      title: json['title'] as String? ?? '',
      preview: json['preview'] as String? ?? '',
      startedAt: _parseDate(json['started_at']),
      updatedAt: _parseDate(json['updated_at']),
      chatToken: json['chat_token'] as String,
      expiresAt: _parseDate(json['chat_token_expires_at']),
    );

VatioConfig _configFrom(_Json json) {
  final workspace = json['workspace'] as String;
  final agent = json['agent'] as _Json? ?? const {};
  final theme = json['theme'] as _Json? ?? const {};
  final ui = json['ui'] as _Json? ?? const {};
  final avatar = agent['avatar_url'];
  return VatioConfig._(
    workspace: workspace,
    environment: json['environment'] as String,
    agentName: agent['name'] as String? ?? workspace,
    avatarUrl: avatar is String ? Uri.tryParse(avatar) : null,
    about: agent['about'] as String?,
    accentColor: theme['accent'] as String?,
    title: ui['title'] as String?,
    greeting: ui['greeting'] as String?,
    suggestions: (ui['suggestions'] as List? ?? const []).cast<String>(),
    locale: json['locale'] as String?,
  );
}

DateTime? _parseDate(Object? value) => value is String ? DateTime.tryParse(value) : null;

VatioAttachmentKind _kindOf(String contentType) {
  if (contentType.startsWith('image/')) return VatioAttachmentKind.image;
  if (contentType.startsWith('audio/')) return VatioAttachmentKind.audio;
  if (contentType.startsWith('video/')) return VatioAttachmentKind.video;
  return VatioAttachmentKind.file;
}

// The server reads the type from the bytes; this only has to be close.
String _contentTypeFor(String filename) {
  final dot = filename.lastIndexOf('.');
  final extension = dot < 0 ? '' : filename.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'heic' => 'image/heic',
    'heif' => 'image/heif',
    'pdf' => 'application/pdf',
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'md' => 'text/markdown',
    'm4a' || 'mp4' => 'audio/mp4',
    'mp3' => 'audio/mpeg',
    'ogg' || 'oga' || 'opus' => 'audio/ogg',
    'wav' => 'audio/wav',
    'aac' => 'audio/aac',
    'flac' => 'audio/flac',
    _ => 'application/octet-stream',
  };
}
