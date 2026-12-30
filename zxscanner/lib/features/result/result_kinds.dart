import 'dart:convert';

import 'package:flutter_zxing/scanner.dart';

import '../../app/l10n.dart';
import '../../data/db/database.dart' show CodeRow;
import '../../platform/online_facts.dart';
import '../../platform/system_actions.dart' show wifiJoinable;
import '../../ui/icons.dart';
import '../create/create_draft.dart' show CreateDraft;
import '../create/scanned_draft.dart';
import 'link_check.dart';
import 'result_card.dart';
import 'result_code.dart';

/// Builds the card of each kind of content (board ZxsResultKinds and the
/// boards of links, Wi‑Fi, contacts, payments, products and one-time
/// passwords). Field names the scanner already has come from its
/// [ScannerLocalizations], the rest from the app's texts.
final class ResultCards {
  const ResultCards({
    required this.l10n,
    required this.texts,
    required this.where,
    required this.now,
  });

  final AppLocalizations l10n;
  final ScannerLocalizations texts;
  final ResultPlatform where;

  /// Today, for expiry dates.
  final DateTime now;

  /// The card of [code]. [joined]: its Wi‑Fi network was joined; [saved]:
  /// it was saved, to be joined once the user allows it; [revealed]: the
  /// hidden fields of a driver's license are shown.
  ///
  /// A code of History can be copied into Create: "Edit a copy" comes
  /// after "Show as code". Share is left out of the smaller actions where
  /// the top of the page has it: wherever there is text to share.
  ResultCard of(
    ResultCode code, {
    bool joined = false,
    bool saved = false,
    bool revealed = false,
  }) {
    final ResultCard card = _of(
      code,
      joined: joined,
      saved: saved,
      revealed: revealed,
    );
    final bool topShare = where.canShare && card.copyText != null;
    final List<ResultAction> chips = <ResultAction>[
      for (final ResultAction a in card.chips)
        if (!topShare || a.intent is! ShareIntent) a,
    ];
    if (_editCopy(code) case final ResultAction copy) {
      final int show = chips.indexWhere(
        (ResultAction a) => a.intent is ShowCodeIntent,
      );
      chips.insert(show < 0 ? chips.length : show + 1, copy);
    }
    return card.withChips(chips);
  }

  /// "Edit a copy" of a code of History whose content Create can make.
  ResultAction? _editCopy(ResultCode code) {
    final CodeRow? row = code.row;
    if (row == null || code.otpWithoutSecret) {
      return null;
    }
    final CreateDraft? draft = draftOfScan(
      code.barcode,
      content: code.content,
      now: now,
    );
    if (draft == null) {
      return null;
    }
    return ResultAction(
      l10n.resultEditCopy,
      EditCopyIntent(draft.kind.name, row.id),
      icon: ZxIcons.create,
    );
  }

  ResultCard _of(
    ResultCode code, {
    required bool joined,
    required bool saved,
    required bool revealed,
  }) {
    final Barcode barcode = code.barcode;
    final BarcodeContent content = code.content;
    if (code.otpWithoutSecret) {
      return _otpKept(code.row!.title);
    }
    switch (content) {
      case final UrlContent url:
        return _url(url, barcode);
      case final WifiContent wifi:
        return _wifi(wifi, barcode, joined: joined, saved: saved);
      case final ContactContent contact:
        return _contact(contact, barcode);
      case final EventContent event:
        return _event(event, barcode);
      case final EmailContent email:
        return _email(email);
      case final PhoneContent phone:
        return _phone(phone);
      case final SmsContent sms:
        return _sms(sms);
      case final GeoContent geo:
        return _geo(geo);
      case final PaymentContent payment:
        return _payment(payment, barcode);
      case final OtpContent otp:
        return _otp(otp);
      case final EsimContent esim:
        return _esim(esim, barcode);
      case final CryptoContent crypto:
        return _crypto(crypto);
      case final WifiDppContent dpp:
        return _dpp(dpp, barcode);
      case final SmartHomeContent home:
        return _smartHome(home);
      case final BoardingPassContent pass:
        return _boardingPass(pass);
      case final DriverLicenseContent id:
        return _license(id, revealed: revealed);
      case final VinContent vin:
        return _vin(vin);
      case final ProductContent product:
        return _product(product);
      case final Gs1Content gs1:
        return _gs1(gs1, barcode);
      case final BinaryContent binary:
        return _binary(binary);
      default:
        return _text(barcode.text);
    }
  }

  // -------------------------------------------------------------------------
  // Common actions.

  ResultAction _copy(String text, [String? label]) => ResultAction(
    label ?? l10n.resultCopy,
    CopyIntent(text),
    icon: ZxIcons.copy,
  );

  ResultAction? _share(String text) => where.canShare
      ? ResultAction(l10n.resultShare, ShareIntent(text), icon: ZxIcons.share)
      : null;

  ResultAction get _showCode => ResultAction(
    l10n.resultShowAsCode,
    const ShowCodeIntent(),
    icon: ZxIcons.qr,
  );

  ResultAction _search(String query, [String? label]) => ResultAction(
    label ?? l10n.resultSearch,
    OpenIntent(searchUri(query)),
    icon: ZxIcons.search,
  );

  String _date(DateTime d) => texts.fullDate(d);

  String _dateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return d.hour == 0 && d.minute == 0
        ? _date(d)
        : '${_date(d)}, ${two(d.hour)}:${two(d.minute)}';
  }

  String _kind(BarcodeContent content, [String? detail]) {
    final String kind = texts.kindOf(content);
    return detail == null ? kind : '$kind · $detail';
  }

  /// The payload the library builds, or `null` when it finds a problem.
  static String? _payload(BarcodeContent content) {
    try {
      return content.toPayload();
    } on ArgumentError {
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Text.

  ResultCard _text(String text) {
    final String trimmed = text.trim();
    final List<String> lines = trimmed.split('\n');
    final bool more = lines.length > 1;
    return ResultCard(
      icon: ZxIcons.text,
      kind: texts.text,
      title: lines.first.trim().isEmpty ? text : lines.first.trim(),
      primary: _copy(text),
      secondary: _search(trimmed),
      chips: <ResultAction>[?_share(text)],
      asRead: more ? text : null,
      copyText: text,
    );
  }

  // -------------------------------------------------------------------------
  // Link.

  ResultCard _url(UrlContent content, Barcode barcode) {
    final LinkCheck check = LinkCheck.of(content.uri ?? content.url);
    final Uri open = check.url.replace(host: check.asciiHost);
    final String address = open.toString();
    final LinkService? service = content.service;
    final bool deceptive = check.verdict == LinkVerdict.deceptive;
    final ResultAction openAction = ResultAction(
      service == null
          ? l10n.resultOpen
          : l10n.resultOpenIn(service.displayName),
      OpenIntent(open, orCopy: address),
      icon: ZxIcons.open,
    );
    return ResultCard(
      icon: kindIcon(content),
      kind: _kind(content),
      title:
          content.title ??
          (check.host.isEmpty
              ? address
              : check.host.replaceFirst(RegExp(r'^www\.'), '')),
      link: check,
      check: _linkCheck(check),
      primary: deceptive ? _copy(address, l10n.resultCopyAddress) : openAction,
      primaryInk: deceptive,
      secondary: deceptive
          ? ResultAction(
              l10n.resultOpenAnyway,
              OpenIntent(open, orCopy: address),
            )
          : _copy(address),
      chips: <ResultAction>[?_share(address), _showCode],
      asRead: barcode.text,
      copyText: address,
    );
  }

  ResultCheck _linkCheck(LinkCheck c) {
    final ResultCheckRow encryption = c.secure
        ? ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.lock,
            title: l10n.resultLinkEncrypted,
            detail: c.verdict == LinkVerdict.deceptive
                ? l10n.resultLinkEncryptedNotWho
                : l10n.resultLinkHttps,
          )
        : ResultCheckRow(
            tone: ResultTone.warn,
            icon: ZxIcons.unlock,
            title: l10n.resultLinkHttp,
            detail: l10n.resultLinkHttpDetail,
          );
    final ResultCheckRow letters = c.international
        ? ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.check,
            title: l10n.resultLinkOneAlphabet,
            detail: l10n.resultLinkOpensAs(c.asciiHost),
          )
        : ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.check,
            title: l10n.resultLinkPlainLetters,
            detail: l10n.resultLinkPlainLettersDetail,
          );
    // Online checks send the address away: shown, marked, and not done
    // until the user turns them on (C2-03 online part, ZS-Р18).
    final ResultCheckRow unshorten = ResultCheckRow(
      tone: ResultTone.off,
      icon: ZxIcons.globe,
      title: l10n.resultLinkUnshorten,
      detail: l10n.resultLinkUnshortenDetail(c.asciiHost),
      online: true,
      live: (LiveLinkCheck.unshorten, c.url),
    );
    final ResultCheckRow safeBrowsing = ResultCheckRow(
      tone: ResultTone.off,
      icon: ZxIcons.globe,
      title: l10n.resultLinkSafeBrowsing,
      detail: l10n.resultLinkSafeBrowsingDetail,
      online: true,
      live: (LiveLinkCheck.safeBrowsing, c.url),
    );
    switch (c.verdict) {
      case LinkVerdict.deceptive:
        return ResultCheck(
          tone: ResultTone.bad,
          icon: ZxIcons.warn,
          title: l10n.resultLinkDeceptive,
          rows: <ResultCheckRow>[
            if (c.lookalike case final Lookalike look)
              ResultCheckRow(
                tone: ResultTone.bad,
                icon: ZxIcons.xcircle,
                title: _lookalike(look),
                detail: c.international
                    ? l10n.resultLinkRealAddress(c.asciiHost)
                    : null,
              ),
            if (c.userInfo case final String user)
              ResultCheckRow(
                tone: ResultTone.bad,
                icon: ZxIcons.xcircle,
                title: l10n.resultLinkUserInfo(c.host, user),
                detail: l10n.resultLinkUserInfoDetail,
              ),
            encryption,
          ],
        );
      case LinkVerdict.unencrypted:
        return ResultCheck(
          tone: ResultTone.warn,
          icon: ZxIcons.unlock,
          title: l10n.resultLinkNotEncrypted,
          rows: <ResultCheckRow>[
            encryption,
            letters,
            if (c.shortener) unshorten,
          ],
        );
      case LinkVerdict.short:
        return ResultCheck(
          tone: ResultTone.neutral,
          icon: ZxIcons.link,
          title: l10n.resultLinkShort,
          rows: <ResultCheckRow>[unshorten, encryption],
        );
      case LinkVerdict.safe:
        return ResultCheck(
          tone: ResultTone.ok,
          icon: ZxIcons.shield,
          title: l10n.resultLinkSafe,
          rows: <ResultCheckRow>[encryption, letters, safeBrowsing],
        );
    }
  }

  String _lookalike(Lookalike look) {
    final String script = switch (look.script) {
      LinkScript.cyrillic => l10n.resultScriptCyrillic,
      LinkScript.greek => l10n.resultScriptGreek,
      LinkScript.armenian => l10n.resultScriptArmenian,
      _ => l10n.resultScriptOther,
    };
    final String? letter = look.letter;
    if (letter == null) {
      return l10n.resultLinkLookalikeWord(look.label, script);
    }
    final String? latin = look.latin;
    return latin == null
        ? l10n.resultLinkMixedLetter(letter, script)
        : l10n.resultLinkLookalikeLetter(letter, script, latin);
  }

  // -------------------------------------------------------------------------
  // Wi‑Fi.

  ResultCard _wifi(
    WifiContent wifi,
    Barcode barcode, {
    required bool joined,
    required bool saved,
  }) {
    final bool canJoin = where.canJoinWifi && wifiJoinable(wifi);
    final String? password = wifi.password == null || wifi.password!.isEmpty
        ? null
        : wifi.password;
    final ResultAction? copyPassword = password == null
        ? null
        : _copy(password, l10n.resultCopyPassword);
    final ResultAction? primary;
    final ResultAction? secondary;
    if (joined) {
      primary = ResultAction(
        l10n.resultWifiConnected,
        null,
        icon: ZxIcons.check,
      );
      secondary = copyPassword;
    } else if (saved) {
      primary = ResultAction(l10n.actionWifiSaved, null, icon: ZxIcons.check);
      secondary = copyPassword;
    } else if (canJoin) {
      primary = ResultAction(
        l10n.resultWifiJoin,
        JoinWifiIntent(wifi),
        icon: ZxIcons.wifi,
      );
      secondary = copyPassword;
    } else {
      primary = copyPassword ?? _copy(wifi.ssid, l10n.resultCopyNetwork);
      secondary = null;
    }
    return ResultCard(
      icon: ZxIcons.wifi,
      kind: _kind(wifi),
      title: wifi.ssid,
      check: joined || saved
          ? ResultCheck(
              tone: ResultTone.ok,
              icon: ZxIcons.okcircle,
              title: joined
                  ? l10n.resultWifiConnectedTo(wifi.ssid)
                  : l10n.actionWifiSavedTo(wifi.ssid),
            )
          : null,
      primary: primary,
      secondary: secondary,
      chips: <ResultAction>[
        _showCode,
        ?_share(
          password == null
              ? wifi.ssid
              : l10n.resultWifiShareText(wifi.ssid, password),
        ),
      ],
      fields: <ResultField>[
        ResultField(l10n.resultNetwork, wifi.ssid, copy: wifi.ssid),
        if (password != null)
          ResultField(l10n.resultPassword, password, mono: true, secret: true),
        ResultField(l10n.resultSecurity, texts.wifiSecurityOf(wifi.security)),
        ResultField(
          l10n.resultHidden,
          wifi.hidden ? l10n.resultYes : l10n.resultNo,
        ),
      ],
      notes: <ResultNote>[
        if (!canJoin && !joined && !saved)
          ResultNote(
            ZxIcons.info,
            where.isWeb ? l10n.resultWifiWeb : l10n.resultWifiManual,
          ),
      ],
      copyText: password ?? wifi.ssid,
    );
  }

  // -------------------------------------------------------------------------
  // Contact, event, e-mail, phone, text message, place.

  ResultCard _contact(ContactContent c, Barcode barcode) {
    final String title =
        c.name ??
        c.organization ??
        (c.phones.isNotEmpty ? c.phones.first : null) ??
        (c.emails.isNotEmpty ? c.emails.first : null) ??
        texts.contact;
    final String subtitle = <String>[
      ?c.title,
      if (c.organization != title) ?c.organization,
    ].join(' · ');
    final String vCard =
        _payload(c) ??
        (barcode.text.trim().toUpperCase().startsWith('BEGIN:VCARD')
            ? barcode.text
            : '');
    final ResultAction add = vCard.isNotEmpty
        ? ResultAction(
            l10n.resultAddContact,
            AddContactIntent(c, vCard),
            icon: ZxIcons.user,
          )
        : _copy(barcode.text);
    return ResultCard(
      icon: ZxIcons.user,
      kind: _kind(c),
      title: title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      primary: add,
      quick: <ResultAction>[
        if (c.phones.isNotEmpty) ...<ResultAction>[
          ResultAction(
            l10n.resultCall,
            OpenIntent(
              Uri(scheme: 'tel', path: _dialable(c.phones.first)),
              orCopy: c.phones.first,
            ),
            icon: ZxIcons.phone,
          ),
          ResultAction(
            l10n.resultMessage,
            OpenIntent(
              Uri(scheme: 'sms', path: _dialable(c.phones.first)),
              orCopy: c.phones.first,
            ),
            icon: ZxIcons.msg,
          ),
        ],
        if (c.emails.isNotEmpty)
          ResultAction(
            texts.email,
            OpenIntent(
              Uri(scheme: 'mailto', path: c.emails.first),
              orCopy: c.emails.first,
            ),
            icon: ZxIcons.mail,
          ),
        if (c.urls.isNotEmpty)
          ResultAction(
            texts.website,
            OpenIntent(c.urls.first, orCopy: '${c.urls.first}'),
            icon: ZxIcons.globe,
          ),
      ],
      fields: <ResultField>[
        for (final String p in c.phones) ResultField(texts.phone, p, copy: p),
        for (final String e in c.emails) ResultField(texts.email, e, copy: e),
        for (final Uri u in c.urls)
          ResultField(
            texts.website,
            u.host.isEmpty ? '$u' : '${u.host}${u.path == '/' ? '' : u.path}',
          ),
        for (final String a in c.addresses)
          ResultField(texts.address, a.replaceAll(RegExp(r',\s*'), ', ')),
        if (c.birthDate case final DateTime d)
          ResultField(texts.birthday, _date(d)),
        if (c.note case final String n) ResultField(texts.note, n),
      ],
      notes: <ResultNote>[
        if (add.intent is AddContactIntent)
          ResultNote(ZxIcons.info, l10n.resultContactNote),
      ],
      copyText: barcode.text,
    );
  }

  static String _dialable(String number) =>
      number.replaceAll(RegExp(r'[\s().-]'), '');

  ResultCard _event(EventContent e, Barcode barcode) {
    final String when = switch (e.end) {
      null => _dateTime(e.start),
      final DateTime end => '${_dateTime(e.start)} – ${_dateTime(end)}',
    };
    final String ics = _payload(e) ?? barcode.text;
    return ResultCard(
      icon: ZxIcons.calendar,
      kind: _kind(e),
      title: e.summary.isEmpty ? texts.event : e.summary,
      subtitle: <String>[when, ?e.location].join(' · '),
      primary: ResultAction(
        l10n.resultAddEvent,
        AddEventIntent(e, ics),
        icon: ZxIcons.calendar,
      ),
      secondary: _copy(barcode.text),
      fields: <ResultField>[
        ResultField(
          texts.eventStart,
          e.allDay ? _date(e.start) : _dateTime(e.start),
        ),
        if (e.end case final DateTime end)
          ResultField(
            texts.eventEnd,
            // An all-day event ends the day before its iCalendar end.
            e.allDay
                ? _date(end.subtract(const Duration(days: 1)))
                : _dateTime(end),
          ),
        if (e.allDay) ResultField(texts.allDay, l10n.resultYes),
        if (e.location case final String l) ResultField(texts.eventLocation, l),
        if (e.description case final String d)
          ResultField(texts.eventDescription, d),
      ],
      copyText: barcode.text,
    );
  }

  ResultCard _email(EmailContent e) {
    final Uri? uri = e.uri;
    return ResultCard(
      icon: ZxIcons.mail,
      kind: _kind(e),
      title: e.address.isEmpty ? texts.email : e.address,
      subtitle: e.subject,
      primary: uri == null
          ? _copy(e.address)
          : ResultAction(
              l10n.resultWriteEmail,
              OpenIntent(uri, orCopy: e.address),
              icon: ZxIcons.mail,
            ),
      secondary: uri == null || e.address.isEmpty ? null : _copy(e.address),
      fields: <ResultField>[
        if (e.address.isNotEmpty) ResultField(l10n.resultTo, e.address),
        if (e.subject case final String s) ResultField(l10n.resultSubject, s),
        if (e.body case final String b) ResultField(l10n.resultMessageText, b),
      ],
      copyText: e.address,
    );
  }

  ResultCard _phone(PhoneContent p) {
    final Uri? uri = p.uri;
    final String vCard =
        _payload(ContactContent(phones: <String>[p.number])) ?? '';
    return ResultCard(
      icon: ZxIcons.phone,
      kind: _kind(p),
      title: p.number,
      primary: uri == null
          ? _copy(p.number)
          : ResultAction(
              l10n.resultCall,
              OpenIntent(uri, orCopy: p.number),
              icon: ZxIcons.phone,
            ),
      secondary: vCard.isNotEmpty
          ? ResultAction(
              l10n.resultAddContact,
              AddContactIntent(
                ContactContent(phones: <String>[p.number]),
                vCard,
              ),
            )
          : null,
      chips: <ResultAction>[if (uri != null) _copy(p.number)],
      copyText: p.number,
    );
  }

  ResultCard _sms(SmsContent s) {
    final Uri? uri = s.uri;
    return ResultCard(
      icon: ZxIcons.msg,
      kind: _kind(s),
      title: s.number,
      subtitle: s.message,
      primary: uri == null
          ? _copy(s.number)
          : ResultAction(
              l10n.resultWriteMessage,
              OpenIntent(uri, orCopy: s.number),
              icon: ZxIcons.msg,
            ),
      secondary: uri == null ? null : _copy(s.number),
      fields: <ResultField>[
        ResultField(l10n.resultTo, s.number),
        if (s.message case final String m)
          ResultField(l10n.resultMessageText, m),
      ],
      copyText: s.number,
    );
  }

  ResultCard _geo(GeoContent g) {
    final String point = '${g.latitude}, ${g.longitude}';
    return ResultCard(
      icon: ZxIcons.pin,
      kind: _kind(g),
      title: coordinates(g.latitude, g.longitude),
      subtitle: g.query,
      primary: ResultAction(
        l10n.resultOpenMaps,
        OpenIntent(mapsUri(g, where), orCopy: point),
        icon: ZxIcons.pin,
      ),
      secondary: _copy(point),
      chips: <ResultAction>[
        ResultAction(
          l10n.actionDirections,
          OpenIntent(directionsUri(g, where), orCopy: point),
          icon: ZxIcons.open,
        ),
      ],
      fields: <ResultField>[
        ResultField(l10n.resultLatitude, '${g.latitude}', mono: true),
        ResultField(l10n.resultLongitude, '${g.longitude}', mono: true),
        if (g.altitude case final double a)
          ResultField(l10n.resultAltitude, l10n.resultMetres('$a')),
        if (g.query case final String q) ResultField(l10n.resultQuery, q),
      ],
      notes: <ResultNote>[ResultNote(ZxIcons.info, l10n.resultGeoNote)],
      copyText: point,
    );
  }

  // -------------------------------------------------------------------------
  // Payments.

  ResultCard _payment(PaymentContent p, Barcode barcode) {
    final String? amount = p.amount;
    final String? account = p.account?.replaceAll(' ', '');
    final String standard = switch (p) {
      EpcPaymentContent() => 'SEPA',
      SwissQrBillContent() => 'Swiss QR-bill',
      GostPaymentContent() => 'ГОСТ',
      UpiPaymentContent() => 'UPI',
      SpaydPaymentContent() => 'SPAYD',
      EmvPaymentContent(:final EmvScheme scheme) => switch (scheme) {
        EmvScheme.pix => 'PIX',
        EmvScheme.payNow => 'PayNow',
        EmvScheme.promptPay => 'PromptPay',
        EmvScheme.qris => 'QRIS',
        EmvScheme.vietQr => 'VietQR',
        EmvScheme.duitNow => 'DuitNow',
        _ => 'EMV',
      },
      _ => '',
    };
    final ResultAction? copyAmount = amount == null
        ? null
        : _copy(amount, l10n.resultCopyAmount);
    ResultAction? primary;
    ResultAction? secondary;
    final List<ResultField> fields = <ResultField>[
      if (p.payee case final String payee) ResultField(texts.payee, payee),
    ];
    switch (p) {
      case final EpcPaymentContent epc:
        primary = _copy(account!, texts.copyIban);
        secondary = copyAmount;
        fields.addAll(<ResultField>[
          _iban(texts.iban, epc.iban),
          if (epc.bic case final String bic)
            ResultField(texts.bic, bic, mono: true, copy: bic),
          if (epc.reference case final String r)
            ResultField(texts.paymentReference, r),
        ]);
      case final SwissQrBillContent bill:
        final SwissAddress c = bill.creditor;
        primary = _copy(account!, texts.copyIban);
        final String? reference = bill.creditorReference;
        secondary = reference == null
            ? copyAmount
            : _copy(reference, l10n.resultCopyReference);
        fields.addAll(<ResultField>[
          _iban(texts.iban, bill.iban),
          if (reference != null)
            ResultField(
              texts.paymentReference,
              groupedInFours(reference),
              mono: true,
              copy: reference,
            ),
          ResultField(
            texts.address,
            <String>[
              <String>[?c.street, ?c.buildingNumber].join(' '),
              '${c.postalCode} ${c.town}',
            ].where((String s) => s.trim().isNotEmpty).join(', '),
          ),
          if (bill.message case final String m)
            ResultField(l10n.resultMessageText, m),
          if (bill.debtor case final SwissAddress d)
            ResultField(texts.payableBy, d.name),
        ]);
      case final GostPaymentContent gost:
        final Map<String, String> details = <String, String>{
          texts.payee: gost.name,
          texts.accountNumber: gost.personalAccount,
          texts.bank: gost.bankName,
          texts.bic: gost.bic,
          l10n.resultCorrespondentAccount: gost.correspondentAccount,
          if (gost.payeeInn case final String inn) texts.inn: inn,
          if (gost.kpp case final String kpp) texts.kpp: kpp,
          if (amount != null) l10n.resultAmount: '$amount RUB',
          if (gost.purpose case final String purpose)
            texts.paymentReference: purpose,
        };
        primary = _copy(
          <String>[
            for (final MapEntry<String, String> e in details.entries)
              '${e.key}: ${e.value}',
          ].join('\n'),
          l10n.resultCopyDetails,
        );
        secondary = _copy(gost.personalAccount, texts.copyAccount);
        fields.addAll(<ResultField>[
          ResultField(
            texts.accountNumber,
            gost.personalAccount,
            mono: true,
            copy: gost.personalAccount,
          ),
          ResultField(texts.bank, gost.bankName),
          ResultField(texts.bic, gost.bic, mono: true),
          ResultField(
            l10n.resultCorrespondentAccount,
            gost.correspondentAccount,
            mono: true,
          ),
          if (gost.payeeInn case final String inn)
            ResultField(texts.inn, inn, mono: true),
          if (gost.kpp case final String kpp)
            ResultField(texts.kpp, kpp, mono: true),
          if (gost.purpose case final String purpose)
            ResultField(texts.paymentReference, purpose),
        ]);
      case final UpiPaymentContent upi:
        final Uri? uri = upi.uri;
        final ResultAction copyId = _copy(upi.address, texts.copyUpiId);
        if (where.android && uri != null) {
          primary = ResultAction(
            l10n.resultPayUpi,
            OpenIntent(uri, orCopy: upi.address),
            icon: ZxIcons.wallet,
          );
          secondary = copyId;
        } else {
          primary = copyId;
          secondary = copyAmount;
        }
        fields.addAll(<ResultField>[
          ResultField(texts.upiId, upi.address, mono: true, copy: upi.address),
          if (upi.note case final String n) ResultField(texts.note, n),
        ]);
      case final EmvPaymentContent emv:
        final String? key = emv.pixKey;
        if (key != null) {
          primary = _copy(barcode.text, l10n.resultCopyPix);
          secondary = _copy(key, texts.copyPixKey);
        } else {
          primary = _copy(barcode.text);
          secondary = copyAmount;
        }
        fields.addAll(<ResultField>[
          if (key != null) ResultField(texts.pixKey, key, mono: true),
          if (emv.merchantCity case final String city)
            ResultField(texts.city, city),
          if (emv.reference case final String r)
            ResultField(texts.transaction, r, mono: true),
          if (!emv.isDynamic && amount == null)
            ResultField(l10n.resultAmount, texts.reusable),
        ]);
      case final SpaydPaymentContent spayd:
        primary = _copy(account!, texts.copyIban);
        secondary = copyAmount;
        fields.addAll(<ResultField>[
          _iban(texts.iban, spayd.iban),
          if (spayd.bic case final String bic)
            ResultField(texts.bic, bic, mono: true),
          if (spayd.variableSymbol case final String vs)
            ResultField(texts.variableSymbol, vs, mono: true, copy: vs),
          if (spayd.message case final String m)
            ResultField(l10n.resultMessageText, m),
          if (spayd.dueDate case final DateTime d)
            ResultField(l10n.resultDue, _date(d)),
        ]);
      default:
        primary = _copy(barcode.text);
    }
    return ResultCard(
      icon: ZxIcons.card,
      kind: standard.isEmpty ? texts.payment : '${texts.payment} · $standard',
      title: texts.amountOf(amount, p.currency),
      subtitle: p.payee,
      check: _paymentCheck(p),
      primary: primary,
      secondary: secondary,
      fields: fields,
      notes: <ResultNote>[
        if (amount == null) ResultNote(ZxIcons.info, texts.payerEntersAmount),
        ResultNote(ZxIcons.shield, l10n.resultPaymentNote),
      ],
      copyText: account ?? barcode.text,
    );
  }

  ResultField _iban(String label, String iban) => ResultField(
    label,
    groupedInFours(iban),
    mono: true,
    copy: iban.replaceAll(' ', ''),
  );

  ResultCheck _paymentCheck(PaymentContent p) {
    final List<ContentIssue> issues = p.validate();
    if (issues.isNotEmpty) {
      return ResultCheck(
        tone: ResultTone.bad,
        icon: ZxIcons.warn,
        title: l10n.resultPaymentProblems,
        rows: <ResultCheckRow>[
          for (final ContentIssue issue in issues)
            ResultCheckRow(
              tone: ResultTone.bad,
              icon: ZxIcons.xcircle,
              title: _issue(issue),
            ),
        ],
      );
    }
    final String? iban = switch (p) {
      EpcPaymentContent(:final String iban) ||
      SwissQrBillContent(:final String iban) ||
      SpaydPaymentContent(:final String iban) => iban.replaceAll(' ', ''),
      _ => null,
    };
    return ResultCheck(
      tone: ResultTone.ok,
      icon: ZxIcons.okcircle,
      title: l10n.resultPaymentAddsUp,
      rows: <ResultCheckRow>[
        if (iban != null && iban.length >= 2)
          ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.check,
            title: l10n.resultIbanRight,
            detail: iban.substring(0, 2),
          ),
        if (p case UpiPaymentContent(:final String address))
          ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.check,
            title: l10n.resultUpiRight,
            detail: address,
          ),
        if (p.amount case final String amount)
          ResultCheckRow(
            tone: ResultTone.ok,
            icon: ZxIcons.check,
            title: l10n.resultAmountRead,
            detail: texts.amountOf(amount, p.currency),
          ),
      ],
    );
  }

  /// A problem the library found, in the app's language.
  String _issue(ContentIssue issue) {
    final String field = switch (issue.field) {
      'iban' => texts.iban,
      'bic' => texts.bic,
      'creditorReference' || 'reference' => texts.paymentReference,
      'amount' => l10n.resultAmount,
      'name' || 'payee' || 'creditor' => texts.payee,
      'address' => texts.upiId,
      'currency' => l10n.resultCurrency,
      _ => issue.field,
    };
    return switch (issue.kind) {
      ContentIssueKind.empty => l10n.resultIssueEmpty(field),
      ContentIssueKind.checksum => l10n.resultIssueChecksum(field),
      ContentIssueKind.tooLong => l10n.resultIssueTooLong(field),
      ContentIssueKind.outOfRange => l10n.resultIssueRange(field),
      ContentIssueKind.conflict => l10n.resultIssueConflict(field),
      _ => l10n.resultIssueInvalid(field),
    };
  }

  // -------------------------------------------------------------------------
  // Apps: one-time passwords, eSIM, crypto, Wi‑Fi Easy Connect.

  ResultCard _otp(OtpContent otp) {
    final String who = otp.issuer ?? otp.account;
    final Uri? uri = otp.uri;
    return ResultCard(
      icon: ZxIcons.key,
      kind: texts.otp,
      title: who,
      subtitle: otp.issuer == null ? null : otp.account,
      primary: uri == null
          ? null
          : ResultAction(
              l10n.resultAddAuthenticator,
              OpenIntent(
                uri,
                orCopy: otp.secret,
                copiedNote: l10n.actionOtpKeyCopied,
              ),
              icon: ZxIcons.key,
            ),
      fields: <ResultField>[
        ResultField(
          texts.otpType,
          otp.type == OtpType.totp ? texts.otpTimeBased : texts.otpCounterBased,
        ),
        ResultField(texts.otpDigits, '${otp.digits}'),
        ResultField(l10n.resultAlgorithm, otp.algorithm.name.toUpperCase()),
        if (otp.type == OtpType.totp)
          ResultField(texts.otpPeriod, texts.seconds(otp.period))
        else
          ResultField(texts.otpCounter, '${otp.counter}'),
        ResultField(
          texts.secret,
          groupedInFours(otp.secret),
          mono: true,
          secret: true,
        ),
      ],
      notes: <ResultNote>[ResultNote(ZxIcons.shield, l10n.resultOtpNote(who))],
    );
  }

  /// A one-time password from History: its secret was never kept.
  ResultCard _otpKept(String who) => ResultCard(
    icon: ZxIcons.key,
    kind: texts.otp,
    title: who.isEmpty ? texts.otp : who,
    notes: <ResultNote>[ResultNote(ZxIcons.shield, l10n.resultOtpNotKept)],
  );

  ResultCard _esim(EsimContent esim, Barcode barcode) => ResultCard(
    icon: ZxIcons.sim,
    kind: _kind(esim),
    title: esim.smdpAddress,
    titleMono: true,
    primary: where.canAddEsim
        ? ResultAction(
            l10n.actionAddEsim,
            AddEsimIntent(barcode.text.trim()),
            icon: ZxIcons.sim,
          )
        : _copy(barcode.text.trim(), l10n.resultCopyCode),
    secondary: where.canAddEsim
        ? _copy(barcode.text.trim(), l10n.resultCopyCode)
        : null,
    fields: <ResultField>[
      ResultField(l10n.resultSmdp, esim.smdpAddress, mono: true),
      if (esim.matchingId case final String id)
        ResultField(texts.matchingId, id, mono: true),
      if (esim.confirmationCodeRequired)
        ResultField(texts.confirmationCode, texts.needed),
    ],
    // Where the system cannot add it, the code to paste in its settings.
    notes: <ResultNote>[
      if (!where.canAddEsim) ResultNote(ZxIcons.info, l10n.resultEsimNote),
    ],
    asRead: barcode.text,
    asReadLabel: l10n.resultActivationCode,
    copyText: barcode.text.trim(),
  );

  ResultCard _crypto(CryptoContent c) {
    final String coin = switch (c.currency) {
      CryptoCurrency.bitcoin => 'Bitcoin',
      CryptoCurrency.ethereum => 'Ethereum',
      CryptoCurrency.litecoin => 'Litecoin',
      CryptoCurrency.nano => 'Nano',
      CryptoCurrency.lightning => 'Lightning',
    };
    final Uri? uri = c.uri;
    return ResultCard(
      icon: ZxIcons.coin,
      kind: _kind(c, coin),
      title: switch (c.amount) {
        final String amount => '$amount ${c.currency.symbol}',
        null => c.label ?? coin,
      },
      subtitle: c.amount == null ? c.message : c.label ?? c.message,
      primary: uri == null
          ? _copy(c.address, l10n.resultCopyAddress)
          : ResultAction(
              l10n.resultOpenWallet,
              OpenIntent(uri, orCopy: c.address),
              icon: ZxIcons.wallet,
            ),
      secondary: uri == null ? null : _copy(c.address, l10n.resultCopyAddress),
      fields: <ResultField>[
        ResultField(texts.address, c.address, mono: true, copy: c.address),
        if (c.amount case final String a)
          ResultField(l10n.resultAmount, '$a ${c.currency.symbol}'),
        if (c.label case final String l) ResultField(l10n.resultLabel, l),
        if (c.message case final String m)
          ResultField(l10n.resultMessageText, m),
      ],
      notes: <ResultNote>[ResultNote(ZxIcons.shield, l10n.resultCryptoNote)],
      copyText: c.address,
    );
  }

  ResultCard _dpp(WifiDppContent dpp, Barcode barcode) => ResultCard(
    icon: ZxIcons.device,
    kind: _kind(dpp),
    title: dpp.information ?? dpp.macAddress ?? texts.wifiDevice,
    primary: _copy(barcode.text.trim()),
    fields: <ResultField>[
      if (dpp.macAddress case final String mac)
        ResultField(texts.macAddress, _mac(mac), mono: true),
      if (dpp.channels case final String channels)
        ResultField(texts.channels, channels),
      if (dpp.information case final String info) ResultField(texts.note, info),
    ],
    notes: <ResultNote>[ResultNote(ZxIcons.info, l10n.resultDppNote)],
    copyText: barcode.text.trim(),
  );

  static String _mac(String mac) => RegExp(r'^[0-9a-fA-F]{12}$').hasMatch(mac)
      ? <String>[for (int i = 0; i < 12; i += 2) mac.substring(i, i + 2)]
            .join(':')
      : mac;

  // -------------------------------------------------------------------------
  // Industry: smart home, boarding passes, driver's licenses, vehicles.

  ResultCard _smartHome(SmartHomeContent home) {
    final bool matter = home.platform == SmartHomePlatform.matter;
    final String code = matter && home.setupCode.length == 8
        ? '${home.setupCode.substring(0, 4)}-${home.setupCode.substring(4)}'
        : matter && home.setupCode.length == 11
        ? '${home.setupCode.substring(0, 4)}-${home.setupCode.substring(4, 7)}'
              '-${home.setupCode.substring(7)}'
        : home.setupCode;
    String hex(int id) => '0x${id.toRadixString(16).toUpperCase()}';
    return ResultCard(
      icon: ZxIcons.home,
      kind: _kind(home, matter ? 'Matter' : 'HomeKit'),
      title: code,
      titleMono: true,
      subtitle: texts.setupCode,
      primary: _copy(home.setupCode, l10n.resultCopyCode),
      fields: <ResultField>[
        if (home.vendorId case final int id)
          ResultField(texts.vendorId, hex(id)),
        if (home.productId case final int id)
          ResultField(texts.productId, hex(id)),
        if (home.discriminator case final int d)
          ResultField(texts.discriminator, '$d'),
        if (home.category case final int c) ResultField(texts.category, '$c'),
        if (home.setupId case final String id) ResultField(texts.setupId, id),
      ],
      notes: <ResultNote>[ResultNote(ZxIcons.info, l10n.resultSmartHomeNote)],
      copyText: home.setupCode,
    );
  }

  ResultCard _boardingPass(BoardingPassContent pass) {
    final BoardingPassLeg first = pass.legs.first;
    String flight(BoardingPassLeg leg) =>
        '${leg.carrier} ${leg.flightNumber.replaceFirst(RegExp('^0+'), '')}';
    final DateTime? day = first.date(now: now);
    return ResultCard(
      icon: ZxIcons.plane,
      kind: _kind(pass, flight(first)),
      title: '${first.from} → ${pass.legs.last.to}',
      subtitle: <String>[
        flight(first),
        if (day != null) texts.dayAndMonth(day),
        if (first.seat.isNotEmpty) '${texts.seat} ${first.seat}',
        pass.passengerName,
      ].join(' · '),
      primary: _copy(first.bookingReference, l10n.resultCopyBooking),
      secondary: _search(
        flight(first).replaceAll(' ', ''),
        l10n.resultFlightStatus,
      ),
      fields: <ResultField>[
        ResultField(texts.passenger, pass.passengerName),
        for (int i = 0; i < pass.legs.length; i++) ...<ResultField>[
          if (pass.legs.length > 1)
            ResultField(
              texts.flightOf(i + 1, pass.legs.length),
              '${pass.legs[i].from} → ${pass.legs[i].to}',
            ),
          ..._leg(pass.legs[i], flight(pass.legs[i])),
        ],
      ],
      copyText: first.bookingReference,
    );
  }

  List<ResultField> _leg(BoardingPassLeg leg, String flight) {
    final DateTime? day = leg.date(now: now);
    return <ResultField>[
      ResultField(l10n.resultFlight, flight, mono: true),
      if (day != null) ResultField(texts.date, texts.dayAndMonth(day)),
      if (leg.seat.isNotEmpty) ResultField(texts.seat, leg.seat),
      if (leg.cabin.isNotEmpty) ResultField(texts.cabin, leg.cabin),
      ResultField(
        texts.booking,
        leg.bookingReference,
        mono: true,
        copy: leg.bookingReference,
      ),
      if (leg.sequenceNumber.isNotEmpty)
        ResultField(texts.sequence, leg.sequenceNumber),
    ];
  }

  ResultCard _license(DriverLicenseContent id, {required bool revealed}) {
    final DateTime? expiry = id.expiryDate;
    final bool expired = expiry != null && expiry.isBefore(now);
    final String where = id.state ?? id.country ?? texts.driverLicense;
    final String name = <String>[
      ?id.firstName,
      ?id.middleName,
      ?id.lastName,
    ].join(' ');
    return ResultCard(
      icon: ZxIcons.idcard,
      kind: _kind(id),
      title: revealed && name.isNotEmpty ? name : where,
      subtitle: revealed ? where : l10n.resultLicenseHidden,
      check: expired
          ? ResultCheck(
              tone: ResultTone.bad,
              icon: ZxIcons.warn,
              title: texts.expired,
            )
          : null,
      primary: revealed
          ? null
          : ResultAction(l10n.resultShowAll, const RevealIntent()),
      fields: revealed
          ? <ResultField>[
              if (name.isNotEmpty) ResultField(l10n.resultName, name),
              if (id.licenseNumber case final String n)
                ResultField(texts.licenseNumber, n, mono: true),
              if (id.birthDate case final DateTime d)
                ResultField(texts.born, _date(d)),
              if (id.issueDate case final DateTime d)
                ResultField(l10n.resultIssued, _date(d)),
              if (expiry != null)
                ResultField(
                  texts.expires,
                  _date(expiry),
                  tone: expired ? ResultTone.bad : null,
                ),
              if (<String>[?id.street, ?id.city, ?id.postalCode]
                  case final List<String> parts when parts.isNotEmpty)
                ResultField(texts.address, parts.join(', ')),
              if (id.state case final String s) ResultField(texts.state, s),
              if (id.country case final String c) ResultField(texts.country, c),
            ]
          : const <ResultField>[],
      notes: <ResultNote>[
        ResultNote(ZxIcons.shield, l10n.resultLicenseNotKept),
      ],
    );
  }

  ResultCard _vin(VinContent vin) {
    final bool checked = vin.hasValidCheckDigit;
    final String region = texts.vinRegionOf(vin.region);
    final int? year = checked ? vin.modelYear : null;
    return ResultCard(
      icon: ZxIcons.car,
      kind: _kind(vin, 'VIN'),
      title: vin.vin,
      titleMono: true,
      subtitle: <String>[region, if (year != null) '$year'].join(' · '),
      primary: _copy(vin.vin),
      online: ResultOnline(
        label: texts.vehicle,
        service: 'NHTSA vPIC',
        title: l10n.resultOnlineOff,
        detail: l10n.resultOnlineSends('NHTSA vPIC'),
        query: FactsQuery(FactsKind.vehicle, vin.vin),
      ),
      fields: <ResultField>[
        ResultField(texts.makerCode, vin.wmi, mono: true),
        ResultField(l10n.resultRegion, region),
        if (year != null) ResultField(texts.modelYear, '$year'),
        ResultField(
          texts.checkDigit,
          checked ? texts.valid : l10n.resultCheckDigitUnused,
        ),
      ],
      copyText: vin.vin,
    );
  }

  // -------------------------------------------------------------------------
  // Products, books, GS1, binary data.

  ResultCard _product(ProductContent p) {
    final String? isbn = p.isbn13;
    final String? issn = p.issn;
    final bool book = isbn != null || issn != null;
    final String title = isbn != null
        ? 'ISBN $isbn'
        : issn != null
        ? 'ISSN $issn'
        : p.number;
    final String service = book ? 'Open Library' : 'Open Food Facts';
    return ResultCard(
      icon: kindIcon(p),
      kind: _kind(p),
      title: title,
      // Periodicals have no service to ask: no online part to turn on.
      online: isbn == null && issn != null
          ? null
          : ResultOnline(
              label: book ? texts.book : texts.product,
              service: service,
              title: l10n.resultOnlineOff,
              detail: l10n.resultOnlineSends(service),
              query: isbn != null
                  ? FactsQuery(FactsKind.book, isbn)
                  : FactsQuery(FactsKind.product, p.number),
            ),
      primary: _search(isbn ?? issn ?? p.number, l10n.resultSearchWeb),
      secondary: _copy(p.number),
      fields: <ResultField>[
        ResultField(texts.gtin, p.gtin, mono: true, copy: p.gtin),
        if (p.isbn10 case final String isbn10)
          ResultField('ISBN-10', isbn10, mono: true),
        if (p.addOn case final String addOn)
          ResultField(texts.addOn, addOn, mono: true),
        if (p.country case final String country)
          ResultField(
            l10n.resultPrefix,
            country,
            detail: l10n.resultPrefixDetail,
          ),
        ResultField(
          texts.checkDigit,
          gtinCheckDigitValid(p.gtin)
              ? texts.valid
              : l10n.resultCheckDigitWrong,
          tone: gtinCheckDigitValid(p.gtin) ? null : ResultTone.bad,
        ),
      ],
      copyText: p.number,
    );
  }

  ResultCard _gs1(Gs1Content gs1, Barcode barcode) {
    final Map<String, String> elements = gs1.elements;
    final DateTime? expiry = gs1.expiryDate;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final bool expired = gs1.isExpired(now);
    final int? daysLeft = expiry == null || expired
        ? null
        : DateTime(
            expiry.year,
            expiry.month,
            expiry.day,
          ).difference(today).inDays;
    final String? id = elements['01'] ?? elements['02'] ?? elements['00'];
    const Set<String> named = <String>{
      '00',
      '01',
      '02',
      '10',
      '15',
      '17',
      '21',
      '37',
    };
    return ResultCard(
      icon: ZxIcons.box,
      kind: _kind(gs1),
      title: id ?? elements['10'] ?? elements['21'] ?? barcode.text,
      titleMono: true,
      subtitle: <String>[
        if (gs1.batch case final String b) '${texts.batch} $b',
        if (expiry != null) '${texts.expires} ${_date(expiry)}',
      ].join(' · '),
      check: expired
          ? ResultCheck(
              tone: ResultTone.bad,
              icon: ZxIcons.warn,
              title: l10n.resultExpiredOn(_date(expiry!)),
              rows: <ResultCheckRow>[
                ResultCheckRow(
                  tone: ResultTone.bad,
                  icon: ZxIcons.xcircle,
                  title: l10n.resultExpiredDetail,
                ),
              ],
            )
          : daysLeft != null && daysLeft <= 30
          ? ResultCheck(
              tone: ResultTone.warn,
              icon: ZxIcons.warn,
              title: l10n.resultExpiresIn(daysLeft),
            )
          : null,
      primary: _copy(barcode.text, l10n.resultCopyFields),
      fields: <ResultField>[
        if (elements['01'] case final String gtin)
          ResultField(texts.gtin, gtin, mono: true, copy: gtin),
        if (elements['02'] case final String gtin)
          ResultField(texts.gtin, gtin, mono: true, copy: gtin),
        if (gs1.sscc case final String sscc)
          ResultField(texts.sscc, sscc, mono: true, copy: sscc),
        if (expiry != null)
          ResultField(
            texts.expires,
            _date(expiry),
            tone: expired
                ? ResultTone.bad
                : daysLeft != null && daysLeft <= 30
                ? ResultTone.warn
                : null,
          ),
        if (gs1.bestBeforeDate case final DateTime d)
          ResultField(texts.bestBefore, _date(d)),
        if (gs1.batch case final String b)
          ResultField(texts.batch, b, mono: true),
        if (gs1.serial case final String s)
          ResultField(texts.serial, s, mono: true),
        if (gs1.count case final int c) ResultField(texts.quantity, '$c'),
        for (final MapEntry<String, String> e in elements.entries)
          if (!named.contains(e.key))
            ResultField('(${e.key})', e.value, mono: true),
      ],
      asRead: barcode.text,
      copyText: barcode.text,
    );
  }

  ResultCard _binary(BinaryContent b) {
    final String hex = hexBytes(b.bytes);
    return ResultCard(
      icon: ZxIcons.binary,
      kind: _kind(b),
      title: texts.byteCount(b.bytes.length),
      subtitle: hexBytes(b.bytes, max: 10),
      primary: _copy(hex, l10n.resultCopyBytes),
      secondary: where.canShare
          ? ResultAction(
              l10n.resultSaveFile,
              SaveFileIntent(b.bytes, 'code.bin'),
              icon: ZxIcons.download,
            )
          : null,
      asRead: hex,
      asReadLabel: l10n.resultBytes(b.bytes.length),
      copyText: hex,
    );
  }
}

/// The bytes of [code] for the technical details: the raw bytes when the
/// engine gave them, else the text as UTF-8.
List<int> resultBytes(ResultCode code) => code.barcode.bytes.isNotEmpty
    ? code.barcode.bytes
    : utf8.encode(code.barcode.text);
