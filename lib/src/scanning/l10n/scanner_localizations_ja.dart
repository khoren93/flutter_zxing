// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'scanner_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class ScannerLocalizationsJa extends ScannerLocalizations {
  ScannerLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get close => 'スキャナを閉じる';

  @override
  String get torchOn => 'ライトをオン';

  @override
  String get torchOff => 'ライトをオフ';

  @override
  String get switchCamera => 'カメラを切り替え';

  @override
  String get pickImage => '写真からコードを読み取る';

  @override
  String get zoom => 'ズーム';

  @override
  String get starting => 'カメラを起動しています…';

  @override
  String get permissionTitle => 'カメラへのアクセスがオフです';

  @override
  String get permissionMessage => 'コードを読み取るには、設定でこのアプリのカメラへのアクセスをオンにしてください。';

  @override
  String get unavailableTitle => 'カメラを使用できません';

  @override
  String get unavailableMessage => '別のアプリが使用中か、このデバイスにカメラがありません。';

  @override
  String get inUseMessage => '別のアプリがカメラを使用しています。そのアプリを閉じて、もう一度お試しください。';

  @override
  String get unsupportedMessage =>
      'ここではカメラを使用できません。Web では、ページを https で開く必要があります。';

  @override
  String get photoFallback => '写真からコードを読み取ることはできます。';

  @override
  String get openSettings => '設定を開く';

  @override
  String get tryAgain => '再試行';

  @override
  String get choosePhoto => '写真を選択';

  @override
  String get noCodeInPhoto => 'この写真にコードが見つかりません';

  @override
  String get backToCamera => 'カメラに戻る';

  @override
  String get backToCodes => 'コード一覧に戻る';

  @override
  String get copy => 'コピー';

  @override
  String get copied => 'コピーしました';

  @override
  String get scanAgain => 'もう一度スキャン';

  @override
  String get done => '完了';

  @override
  String get scanned => 'スキャン済み';

  @override
  String get emptyList => 'スキャンしたコードがここに表示されます';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件',
    );
    return '$_temp0';
  }

  @override
  String byteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count バイト',
    );
    return '$_temp0';
  }

  @override
  String get link => 'リンク';

  @override
  String get wifi => 'Wi‑Fi ネットワーク';

  @override
  String get wifiPassword => 'パスワードはコード内';

  @override
  String wifiSecurity(String security) {
    String _temp0 = intl.Intl.selectLogic(security, {
      'none': 'オープンネットワーク',
      'wep': 'WEP',
      'wpa': 'WPA',
      'wpa3': 'WPA3',
      'enterprise': 'エンタープライズ',
      'other': '保護あり',
    });
    return '$_temp0';
  }

  @override
  String get contact => '連絡先';

  @override
  String get event => 'イベント';

  @override
  String get email => 'メール';

  @override
  String get phone => '電話';

  @override
  String get sms => 'SMS';

  @override
  String get location => '場所';

  @override
  String get gs1 => 'GS1';

  @override
  String get faceTime => 'FaceTime';

  @override
  String get payment => '支払い';

  @override
  String get otp => 'ワンタイムパスワード';

  @override
  String get esim => 'eSIM';

  @override
  String get crypto => '暗号資産での支払い';

  @override
  String get wifiDevice => 'Wi‑Fi デバイス';

  @override
  String get smartHome => 'スマートホームデバイス';

  @override
  String get boardingPass => '搭乗券';

  @override
  String get driverLicense => '運転免許証';

  @override
  String get vehicle => '車両';

  @override
  String get product => '商品';

  @override
  String get book => '書籍';

  @override
  String get organization => '組織';

  @override
  String get jobTitle => '役職';

  @override
  String get website => 'Web サイト';

  @override
  String get note => 'メモ';

  @override
  String get birthday => '誕生日';

  @override
  String get eventStart => '開始';

  @override
  String get eventEnd => '終了';

  @override
  String get allDay => '終日';

  @override
  String get eventLocation => '場所';

  @override
  String get eventDescription => '説明';

  @override
  String get payee => '受取人';

  @override
  String get secret => 'シークレット';

  @override
  String get show => '表示';

  @override
  String get hide => '隠す';

  @override
  String get otpType => '種類';

  @override
  String get otpTimeBased => '時間ベース';

  @override
  String get otpCounterBased => 'カウンタベース';

  @override
  String get otpDigits => '桁数';

  @override
  String get otpPeriod => '更新間隔';

  @override
  String get otpCounter => 'カウンタ';

  @override
  String seconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get matchingId => 'Matching ID';

  @override
  String get confirmationCode => '確認コード';

  @override
  String get needed => '必要';

  @override
  String get setupCode => 'セットアップコード';

  @override
  String get vendorId => 'メーカー';

  @override
  String get productId => '製品';

  @override
  String get discriminator => '識別子';

  @override
  String get category => 'カテゴリ';

  @override
  String get setupId => 'Setup ID';

  @override
  String get gtin => 'GTIN';

  @override
  String get addOn => 'アドオン';

  @override
  String get passenger => '搭乗者';

  @override
  String get date => '日付';

  @override
  String get seat => '座席';

  @override
  String get cabin => 'クラス';

  @override
  String get booking => '予約番号';

  @override
  String get sequence => '搭乗順';

  @override
  String flightOf(int flight, int count) {
    return 'フライト $flight/$count';
  }

  @override
  String get licenseNumber => '番号';

  @override
  String get born => '生年月日';

  @override
  String get expires => '有効期限';

  @override
  String get city => '市区町村';

  @override
  String get state => '州';

  @override
  String get country => '国';

  @override
  String get expired => '期限切れ';

  @override
  String get makerCode => 'メーカーコード';

  @override
  String get modelYear => 'モデル年';

  @override
  String get checkDigit => 'チェックディジット';

  @override
  String get valid => '有効';

  @override
  String get macAddress => 'MAC';

  @override
  String get channels => 'チャンネル';

  @override
  String monthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'jan': '1月',
      'feb': '2月',
      'mar': '3月',
      'apr': '4月',
      'may': '5月',
      'jun': '6月',
      'jul': '7月',
      'aug': '8月',
      'sep': '9月',
      'oct': '10月',
      'nov': '11月',
      'dec': '12月',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String dayMonth(int day, String month) {
    return '$month$day日';
  }

  @override
  String dayMonthYear(int day, String month, int year) {
    return '$year年$month$day日';
  }

  @override
  String vinRegion(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'africa': 'アフリカ',
      'asia': 'アジア',
      'europe': 'ヨーロッパ',
      'northAmerica': '北アメリカ',
      'oceania': 'オセアニア',
      'southAmerica': '南アメリカ',
      'other': '不明',
    });
    return '$_temp0';
  }

  @override
  String amount(String amount, String currency) {
    return '$amount $currency';
  }

  @override
  String get anyAmount => '金額指定なし';

  @override
  String get payerEntersAmount => '支払う人が金額を入力します';

  @override
  String get reusable => '繰り返し使用可';

  @override
  String get copyIban => 'IBAN をコピー';

  @override
  String get copyAccount => '口座番号をコピー';

  @override
  String get copyUpiId => 'UPI ID をコピー';

  @override
  String get copyPixKey => 'キーをコピー';

  @override
  String get iban => 'IBAN';

  @override
  String get bic => 'BIC';

  @override
  String get accountNumber => '口座番号';

  @override
  String get paymentReference => '参照番号';

  @override
  String get address => '住所';

  @override
  String get payableBy => '支払者';

  @override
  String get bank => '銀行';

  @override
  String get inn => 'INN';

  @override
  String get kpp => 'KPP';

  @override
  String get upiId => 'UPI ID';

  @override
  String get pixKey => 'PIX キー';

  @override
  String get transaction => '取引';

  @override
  String get variableSymbol => '可変記号';

  @override
  String get binary => 'バイナリデータ';

  @override
  String get text => 'テキスト';

  @override
  String get batch => 'ロット';

  @override
  String get serial => 'シリアル番号';

  @override
  String get sscc => 'SSCC';

  @override
  String get quantity => '数量';

  @override
  String get bestBefore => '賞味期限';

  @override
  String get loyaltyCard => 'ポイントカード';

  @override
  String get cardNumber => 'カード番号';

  @override
  String get accepted => '受け付けました';

  @override
  String get needsAttention => 'このコードを確認してください';

  @override
  String get rejected => '受け付けられません';

  @override
  String checkedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件チェックイン済み',
    );
    return '$_temp0';
  }

  @override
  String codesInView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のコード',
    );
    return '$_temp0';
  }

  @override
  String get pickCode => 'このコードを選択';

  @override
  String get scanCode => 'コードをスキャン';

  @override
  String get hintCode => 'カメラをコードに向けてください';

  @override
  String get hintQrCode => 'QR コードに向けてください';

  @override
  String get hintBarcode => 'バーコードに向けてください';

  @override
  String get hintCloser => 'もっと近づけてください';

  @override
  String get hintTicket => 'チケットに向けてください';

  @override
  String get hintDataMatrix => 'Data Matrix に向けてください';

  @override
  String get hintPick => 'コードをタップしてください';

  @override
  String get hintKiosk => 'コードをカメラにかざしてください';

  @override
  String get hintVin => 'フロントガラスまたはドアピラー';

  @override
  String get hintCard => 'カードのバーコードに向けてください';

  @override
  String get hintField => 'コードに向けてください';

  @override
  String get titlePayment => 'QR で支払う';

  @override
  String get titleTicket => 'チケットをスキャン';

  @override
  String get titleSignIn => 'スキャンしてサインイン';

  @override
  String get focusLocked => 'フォーカスをロック中';

  @override
  String get unlockFocus => 'フォーカスと露出をロック中。ロックを解除';

  @override
  String get lockFocusOnWindow => '枠にフォーカスをロック';

  @override
  String get settings => '設定';

  @override
  String get viewfinder => 'ファインダー';

  @override
  String guideMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '上に動かしてください',
      'down': '下に動かしてください',
      'left': '左に動かしてください',
      'right': '右に動かしてください',
      'upLeft': '左上に動かしてください',
      'upRight': '右上に動かしてください',
      'downLeft': '左下に動かしてください',
      'downRight': '右下に動かしてください',
      'other': 'カメラを動かしてください',
    });
    return '$_temp0';
  }

  @override
  String get guideHoldStill => 'そのまま動かさないでください';

  @override
  String codeFound(String code) {
    return 'コードが見つかりました：$code';
  }
}
