# A ready-made screen

`BarcodeScanner(template: ...)` puts a whole screen around the camera: glass
buttons (close, torch, photo, zoom, camera switch), a hint, brackets that
lock onto the code, and a sheet with what the code holds and what to do with
it.

```dart
BarcodeScanner(
  template: const ScannerTemplate.content(),
  onDetect: (capture) => print(capture.barcode.text),
)
```

<LiveDemo query="template=content" shot="content" label="The Content template in the demo" />

## Pick a template

| Template | For |
|---|---|
| `ScannerTemplate.minimal()` | Any code, with a sheet that shows what is in it; the default of `scanBarcode` |
| `ScannerTemplate.payment()` | Paying with a QR code: the window high up, your payment sheet below |
| `ScannerTemplate.retail()` | Product and shipping barcodes in a row: dark glass, the torch, a list with counts |
| `ScannerTemplate.ticket()` | Boarding passes, tickets and IDs (PDF417, Aztec, QR, Data Matrix), your sheet with the fields |
| `ScannerTemplate.content()` | Everyday QR codes (links, Wi-Fi, contacts, events): dark glass, your actions such as Open or Connect |
| `ScannerTemplate.product()` | Products and books: EAN and UPC, a sheet with the GTIN or ISBN |
| `ScannerTemplate.small()` | Small codes on parts and boards: a small window, 2× zoom from the start |
| `ScannerTemplate.signIn()` | Signing in or pairing with a QR code on another screen: closes with the code accepted |
| `ScannerTemplate.checkIn(check:)` | Tickets at the door: scanning never stops, a green, amber or red verdict for each code, a counter |
| `ScannerTemplate.pharma()` | Medicine packs: GS1 Data Matrix with the GTIN, batch, serial and expiry date, marked when expired |
| `ScannerTemplate.pick()` | Several codes in view or on a photo: no window, a label on every code, a tap picks one |
| `ScannerTemplate.logistics()` | Shipping labels: GS1-128 with SSCC, GTIN, quantity and batch in a list |
| `ScannerTemplate.kiosk()` | Self-service: the front camera, no buttons, large text, verdicts that hide by themselves |
| `ScannerTemplate.fullscreen()` | The whole camera without a window: the brackets appear on the code |
| `ScannerTemplate.vin()` | Vehicle identification numbers on the windshield or the door pillar |
| `ScannerTemplate.loyalty()` | Loyalty and membership cards: the card number large |

See them all in the [template gallery](../templates).

## What happens with a code

A template's `mode` decides what happens with the codes it finds:

| `ScannerMode` | What happens |
|---|---|
| `single` | Scanning pauses and a sheet shows the code. Several codes in view, or on a photo, get a label each, and a tap takes one |
| `collect` | Codes go into a list with counts, and scanning goes on |
| `continuous` | Each code gets a short verdict, and scanning goes on |
| `pick` | Every code in view gets a label, and a tap picks one |

Each template has the mode it needs. `copyWith` changes it, and any other
setting:

```dart
BarcodeScanner(
  template: const ScannerTemplate.minimal().copyWith(
    mode: ScannerMode.collect,
    onDone: () => (items) => print('${items.length} codes'),
  ),
)
```

A field that can be empty takes a function that returns the new value, as
`onDone` above: `() => null` clears it. For `title` and `hint`, `() => null`
gives back the template's own text; pass `() => ''` for none.

```dart
BarcodeScanner(
  template: ScannerTemplate.pick(
    onPick: (barcode, capture) => print(barcode.text),
  ),
)
```

## Check each code

A `check` accepts, flags or refuses each code before anything else happens,
such as a ticket at the door or a sign-in code of your own service. It may
be asynchronous. The scanner shows the verdict in green, amber or red, with
a haptic and a sound of its own for each.

```dart
final Set<String> checkedIn = {};

Widget door() => BarcodeScanner(
  template: ScannerTemplate.checkIn(
    check: (barcode) async {
      final String ticket = barcode.text;
      if (!ticket.startsWith('TICKET-')) {
        return const ScanVerdict.reject(title: 'Not a ticket');
      }
      if (!checkedIn.add(ticket)) {
        return ScanVerdict.warn(title: ticket, message: 'Already checked in');
      }
      return ScanVerdict.accept(title: ticket, message: 'Welcome');
    },
  ),
);
```

### What the check found

A check that looks the code up, such as a loyalty card in your system,
passes what it found on to the result sheet. The default sheet shows the
verdict's title and message under the code, and `data` goes to the buttons
as `result.verdict?.data`. The check may wait for your server;
`resultBuilder` and `actionsBuilder` run synchronously, so the work belongs
in the check.

`openScanner` opens a template as a screen of its own and returns what the
sheet passes to `result.finish`, here the member:

```dart
typedef Member = ({String name, int points});

Future<Member?> findMember(String card) async => (name: 'Anna', points: 1240);

Future<void> attachCard(BuildContext context) async {
  final Member? member = await openScanner<Member>(
    context,
    template: ScannerTemplate.loyalty(
      check: (barcode) async {
        final Member? member = await findMember(barcode.text);
        if (member == null) return const ScanVerdict.reject(title: 'Unknown card');
        return ScanVerdict.accept(
          title: member.name,
          message: '${member.points} points',
          data: member,
        );
      },
      actionsBuilder: (context, result) => [
        ScannerAction(
          label: 'Attach to the sale',
          primary: true,
          onPressed: () => result.finish(result.verdict?.data),
        ),
        ScannerAction.scanAgain(result.scanAgain),
      ],
    ),
  );
  if (member != null) print('${member.name}: ${member.points} points');
}
```

In collect mode each `CollectedBarcode` keeps its `verdict` too.

## The result sheet

`actionsBuilder` sets the buttons of the result sheet. `ScannerResult` has
the code, its capture, the check's verdict and the default buttons. A sheet
fills one button with the accent, the first primary one, so yours can go
before the default buttons as they are:

```dart
BarcodeScanner(
  template: ScannerTemplate.content(
    actionsBuilder: (context, result) => [
      if (result.barcode.content.uri case final Uri uri)
        ScannerAction(
          label: 'Open',
          primary: true,
          onPressed: () => launchUrl(uri),
        ),
      ...result.defaultActions,
    ],
  ),
)
```

`resultBuilder` replaces the whole sheet with your own widget, or returns
`null` for the default sheet, such as for a code of another kind:

```dart
BarcodeScanner(
  template: ScannerTemplate.content(
    resultBuilder: (context, result) => switch (result.barcode.content) {
      WifiContent(:final ssid) => ScannerSheet(
        label: ssid,
        child: ScannerActions([
          ScannerAction(label: 'Join $ssid', primary: true, onPressed: () {}),
          ScannerAction.scanAgain(result.scanAgain),
        ]),
      ),
      _ => null,
    },
  ),
)
```

`result.scanAgain` hides the sheet and scans the next code,
`result.finish(value)` closes the screen with a value (what `openScanner`
returns), and `result.backToCodes` goes back to the codes of
`ScannerTemplate.pick()` (pick mode); it is `null` in the other modes.

Two buttons come ready-made, with their text in the app's language and
their icons from the theme ([Icons](./theming#icons)):

| Button | What it does |
|---|---|
| `ScannerAction.scanAgain(result.scanAgain)` | "Scan again" |
| `ScannerAction.copy(text)` | Copies the text, and shows that it did |

Both take `primary:` and `label:`; an empty `label` shows the icon alone. In a sheet of your own,
`BarcodeResultSheet(barcode, verdict: result.verdict, actions: ...)` shows
the default sheet with the check's verdict.

With
`showResult: false` there is no sheet: the brackets lock onto the code, the
scanner pauses, and the app handles `onDetect` and calls
`controller.resume()` to scan the next code.

## Other settings

Every template takes these, in its constructor or in `copyWith`:

| Setting | What it does |
|---|---|
| `formats` | The formats to look for |
| `scanWindow` | The part of the preview that is decoded: its size and place. The theme's `windowShape` draws it round ([Colours and texts](./theming#the-window-s-shape)) |
| `title`, `hint` | The texts above and under the window; each template has its own, in the app's language ([Texts and languages](./theming#texts-and-languages)) |
| `hintIcon`, `largeHint` | An icon before the hint; the title and hint large in a panel at the bottom, for a screen read from a step away |
| `facing`, `initialZoom` | The camera to start with and its zoom |
| `mirror` | Whether the camera preview is a mirror image: `PreviewMirror.auto` (front cameras and webcams), `on` or `off` |
| `repeatAfter` | How long a code must be out of view before it counts again: 1 second by default; longer, such as 10 seconds, keeps a list from counting a box twice |
| `torchButton`, `photoButton`, `zoomButtons`, `switchCameraButton`, `closeButton` | Which buttons show; the photo button only with `onPickImage` |
| `onPickImage` | Picks photos and reads them with `controller.readImage`, for example with `image_picker` ([A photo the user picks](../reading/images#a-photo-the-user-picks)); `BarcodeScanner.onPickImage` replaces it |
| `controlsLayout`, `torchPosition` | Where the buttons go ([The buttons](#the-buttons)) |
| `onClose` | What the close button does; `Navigator.maybePop` by default |
| `onOpenSettings` | Opens the app's settings from the error card when camera access is off |
| `hiddenExit` | A long press of two seconds in the top-left corner closes the screen: a way out for staff on a kiosk without buttons |
| `showResult` | Whether a sheet shows the code; see above |
| `resultHeader` | What the default sheet shows next to its title: `ResultHeader.picture` of the code, an `icon` of its kind, the number of a `card`, or `none` |
| `closeOnResult` | Once a code is accepted, close the screen with the `Barcode` as the route's result, instead of showing a sheet; a screen that does not close, such as the app's first, shows the sheet |
| `resumeAfter` | How long a result shows before scanning goes on by itself: the verdict in continuous mode (2 seconds by default), or the sheet in single mode (`null` waits for the user) |
| `counter` | In continuous mode, a counter of the accepted codes at the top |
| `haptics`, `sound` | A haptic and the system click when a code is found, and stronger ones for a flagged or refused code |
| `onFeedback` | Your own sound or haptic for each outcome, instead of `haptics` and `sound` ([below](#your-own-sound)) |
| `theme` | The template's colours, window, scan line, glass, text styles and icons, over the app's `ScannerScope` ([Colours and texts](./theming)) |

### Your own sound

`onFeedback` replaces the template's haptic and system sound with yours,
such as your app's beep from an audio package. It is told what happened to
the code: `found` (no check), `accepted`, `warned` or `rejected` by a
check.

```dart
Future<void> play(String sound) async {
  // Your app's audio, e.g. an AudioPlayer.
}

final ScannerTemplate door = ScannerTemplate.checkIn(
  check: (barcode) => barcode.text.startsWith('TICKET-')
      ? const ScanVerdict.accept()
      : const ScanVerdict.reject(title: 'Not a ticket'),
  onFeedback: (kind) => switch (kind) {
    ScanFeedback.found || ScanFeedback.accepted => play('beep'),
    ScanFeedback.warned => play('chime'),
    ScanFeedback.rejected => play('buzz'),
  },
);
```

With `onFeedback` set, `haptics` and `sound` are not played; play a haptic
in it too if you want one. A scanner without a template has no sound of its
own: play yours in `onDetect`.

## The buttons

The photo button, the zoom presets and the camera switch are the
template's controls. `controlsLayout` says where they go:

| Layout | Where |
|---|---|
| `ScannerControlsLayout.adaptive` | A row at the bottom: photo at the left, zoom in the middle, camera switch at the right. In landscape, a column at the right. The default |
| `ScannerControlsLayout.sideColumn` | A column at the right, beside the window, as on a tablet. With no room beside the window, as on a phone in portrait, as `adaptive` |
| `ScannerControlsLayout.topBar` | A row under the close button and the title. Where it would run into the window, in landscape or with a window high up, as `adaptive` |

The torch is at the top right; `torchPosition:
ScannerTorchPosition.withControls` puts it with the controls, after them.
Every layout keeps the buttons clear of the scan window and the hint, and
hides them under a result sheet.

```dart
BarcodeScanner(
  template: const ScannerTemplate.minimal(
    controlsLayout: ScannerControlsLayout.topBar,
    torchPosition: ScannerTorchPosition.withControls,
  ),
)
```

### Buttons of your own

Anywhere else, turn the template's buttons off and place your own with
`foregroundBuilder`, relative to the scan window it gives you. The
built-in `TorchButton` works there with the scanner's controller,
`PickImageButton` calls your photo picker, and a `ScannerButton` takes your
icon and action:

```dart
BarcodeScanner(
  template: const ScannerTemplate.minimal(
    torchButton: false,
    photoButton: false,
  ),
  foregroundBuilder: (context, layout) => Positioned(
    left: 0,
    right: 0,
    // Under the window and its hint.
    top: layout.scanWindow.bottom + 72,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 24,
      children: [
        TorchButton(layout.controller),
        // Picks and reads a photo, as onPickImage does.
        PickImageButton(onPressed: () {}),
        ScannerButton(
          icon: const ScannerIconData.fromIconData(Icons.help_outline),
          label: 'Help',
          onPressed: () {},
        ),
      ],
    ),
  ),
)
```

The foreground shows in every state of the camera: hide your buttons while
a result shows (`layout.state.status != ScannerStatus.running`), and find
them a place in landscape, where the window reaches the bottom. The
[Buttons of your own](../use-cases#buttons-of-your-own) use case does both.
