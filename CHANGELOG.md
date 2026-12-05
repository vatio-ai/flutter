## 0.6.0

- Options and cards from a tool. A `VatioButton` of type `reply` is an option
  to tap (`isReply`, with its `id` and an optional `description`), and
  `VatioChat.tap(button)` sends the visitor's tap on one: it shows as their
  message at once, pending, like `send`, and throws `unknown_button` for an
  option the latest replies do not offer. `VatioMessage.cards` lists the cards
  a reply shows (`VatioCard`: `title`, `text`, `image`, `button`), and
  `VatioMessage.buttonId` is the option's id on the visitor's message that was
  a tap. `textWithoutButtons` also leaves out the lines that name an option or
  a card. A url button's `url` stays a `String`, empty on an option. See
  https://vatio.ai/docs/buttons#in-your-app.

## 0.5.0

- A debug build (`flutter run`) sends `Vatio-Debug-Build: 1`, so it talks to
  the newest version of the agent, the one the team has, with the same
  publishable key as the release build; its conversations are the team's. A
  release or profile build talks to the version everyone has, as before. See
  https://vatio.ai/docs/channels/widget#publishable-keys.

## 0.4.0

- `VatioMessage.confirmation`: the card a tool declared `approval: {by: contact}`
  puts on the reply that asked for it (`VatioConfirmation`: `text`, `status`,
  `expiresAt`, `message`, `isOpen`), and `VatioChat.answerConfirmation(id,
  confirm:)`, the visitor's tap. A card that changes (answered, lapsed) updates
  its message in place; a voice note's transcript update keeps it. See
  https://vatio.ai/docs/sdk/flutter#confirmation-cards.

## 0.3.0

- `Vatio.conversation(id, visitorToken:)` and `VatioChat.openById(id)` open a
  conversation by its id, such as the `chat_id` a push notification carried
  about a message the agent wrote first. Vatio hands it over only to the
  person it belongs to: their signed token for a conversation they had signed
  in, on any device, or the install an anonymous one started on. Otherwise
  they throw `not_found`.
- With Vatio 0.151.0, `conversations()` also lists a signed-in visitor's
  conversations the agent started before they answered: `title` is empty, and
  `preview` is what the agent wrote.

## 0.2.0

- `VatioMessage.buttons`: the links the agent's reply sends as buttons, each
  with its `title` and `url`, and `textWithoutButtons`, the message's content
  without those links, to draw above them. See https://vatio.ai/docs/links#buttons.

## 0.1.1

- `conversations(visitorToken:)` lists a signed-in visitor's conversations by
  their token, with no visitor id stored on the device, so they come back after
  a reinstall or on another device. It returned an empty list for a visitor
  who signed in after starting the conversation.

## 0.1.0

- First release: `Vatio` and `VatioChat`, the conversation the iOS and Android
  SDKs give, as a `ChangeNotifier` — messages, typing and connection status,
  files and voice notes, the feedback moment, signed-in visitors and past
  conversations.
