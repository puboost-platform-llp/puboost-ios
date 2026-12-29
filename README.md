# Puboost for iPhone

Sends your iPhone app's visits and events to [Puboost](https://www.puboost.com). It needs iOS 13 or later.

## Set it up

1. In Xcode, open **File**, then **Add Package Dependencies**, and paste `https://github.com/puboost-platform-llp/puboost-ios`.
2. Add **Puboost** to your app.
3. Start it as your app launches, with the key Puboost shows for this app under **Data sources**.

```swift
import Puboost

Puboost.start(key: "YOUR-KEY")
```

## Say what happens

```swift
Puboost.screen("Home")

Puboost.track("order_placed", [
  "order_id": "1042",
  "value": 499,
  "currency": "INR"
])
```

## Say who it is

After someone signs in or gives you their details. It needs a phone number or an email.

```swift
Puboost.identify(phone: user.phone, email: user.email)
```

When they sign out, call `Puboost.reset()`.

## What it sends

- Each screen and event you name, and, unless you turn it off, when the app is installed, opened or updated.
- The app's name and version, the phone's model and system version, its language and time zone, and whether it is on Wi-Fi.
- What you pass to `identify`, only when you call it.

It takes the phone's own id, its name and any advertising id off every event, and asks Puboost not to keep the address
the event came from. Leave emails and phone numbers out of events: give them to `identify`.

## Asking first

If you ask people before measuring, start switched off and turn it on after they agree. Keep their answer in your app and
pass it each time it starts.

```swift
Puboost.start(key: "YOUR-KEY", options: PuboostOptions(enabled: agreed))

Puboost.setEnabled(true)
```

## Licence

MIT. It is built on [analytics-swift](https://github.com/segmentio/analytics-swift), also MIT.
