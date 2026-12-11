// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'scanner_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Armenian (`hy`).
class ScannerLocalizationsHy extends ScannerLocalizations {
  ScannerLocalizationsHy([String locale = 'hy']) : super(locale);

  @override
  String get close => 'Փակել սկաները';

  @override
  String get torchOn => 'Միացնել լապտերը';

  @override
  String get torchOff => 'Անջատել լապտերը';

  @override
  String get switchCamera => 'Փոխել տեսախցիկը';

  @override
  String get pickImage => 'Կարդալ կոդը լուսանկարից';

  @override
  String get zoom => 'Խոշորացում';

  @override
  String get starting => 'Տեսախցիկը միանում է…';

  @override
  String get permissionTitle => 'Տեսախցիկի հասանելիությունն անջատված է';

  @override
  String get permissionMessage =>
      'Կոդեր սկանավորելու համար Կարգավորումներում թույլատրեք այս հավելվածին օգտվել տեսախցիկից։';

  @override
  String get unavailableTitle => 'Տեսախցիկը հասանելի չէ';

  @override
  String get unavailableMessage =>
      'Հնարավոր է՝ այն օգտագործում է մեկ այլ հավելված, կամ այս սարքում տեսախցիկ չկա։';

  @override
  String get inUseMessage =>
      'Տեսախցիկն օգտագործում է մեկ այլ հավելված։ Փակեք այն և նորից փորձեք։';

  @override
  String get unsupportedMessage =>
      'Տեսախցիկն այստեղ հասանելի չէ։ Բրաուզերում էջը պետք է բացված լինի https-ով։';

  @override
  String get photoFallback => 'Կոդը կարելի է կարդալ լուսանկարից։';

  @override
  String get openSettings => 'Բացել Կարգավորումները';

  @override
  String get tryAgain => 'Նորից փորձել';

  @override
  String get choosePhoto => 'Ընտրել լուսանկար';

  @override
  String get noCodeInPhoto => 'Այս լուսանկարում կոդ չկա';

  @override
  String get backToCamera => 'Վերադառնալ տեսախցիկին';

  @override
  String get backToCodes => 'Վերադառնալ կոդերին';

  @override
  String get copy => 'Պատճենել';

  @override
  String get copied => 'Պատճենվեց';

  @override
  String get scanAgain => 'Նորից սկանավորել';

  @override
  String get done => 'Պատրաստ է';

  @override
  String get scanned => 'Սկանավորված';

  @override
  String get emptyList => 'Սկանավորված կոդերը կհայտնվեն այստեղ';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count տարր',
      one: '$count տարր',
    );
    return '$_temp0';
  }

  @override
  String byteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count բայթ',
      one: '$count բայթ',
    );
    return '$_temp0';
  }

  @override
  String get link => 'Հղում';

  @override
  String get wifi => 'Wi‑Fi ցանց';

  @override
  String get wifiPassword => 'գաղտնաբառը կոդում է';

  @override
  String wifiSecurity(String security) {
    String _temp0 = intl.Intl.selectLogic(security, {
      'none': 'Բաց ցանց',
      'wep': 'WEP',
      'wpa': 'WPA',
      'wpa3': 'WPA3',
      'enterprise': 'Կորպորատիվ',
      'other': 'Պաշտպանված',
    });
    return '$_temp0';
  }

  @override
  String get contact => 'Կոնտակտ';

  @override
  String get event => 'Իրադարձություն';

  @override
  String get email => 'Էլ. փոստ';

  @override
  String get phone => 'Հեռախոս';

  @override
  String get sms => 'SMS հաղորդագրություն';

  @override
  String get location => 'Տեղադրություն';

  @override
  String get gs1 => 'GS1';

  @override
  String get faceTime => 'FaceTime';

  @override
  String get payment => 'Վճարում';

  @override
  String get otp => 'Միանգամյա գաղտնաբառ';

  @override
  String get esim => 'eSIM';

  @override
  String get crypto => 'Կրիպտովճարում';

  @override
  String get wifiDevice => 'Wi‑Fi սարք';

  @override
  String get smartHome => 'Խելացի տան սարք';

  @override
  String get boardingPass => 'Նստեցման կտրոն';

  @override
  String get driverLicense => 'Վարորդական վկայական';

  @override
  String get vehicle => 'Ավտոմեքենա';

  @override
  String get product => 'Ապրանք';

  @override
  String get book => 'Գիրք';

  @override
  String get organization => 'Կազմակերպություն';

  @override
  String get jobTitle => 'Պաշտոն';

  @override
  String get website => 'Կայք';

  @override
  String get note => 'Նշում';

  @override
  String get birthday => 'Ծննդյան օր';

  @override
  String get eventStart => 'Սկիզբ';

  @override
  String get eventEnd => 'Ավարտ';

  @override
  String get allDay => 'Ամբողջ օրը';

  @override
  String get eventLocation => 'Վայր';

  @override
  String get eventDescription => 'Նկարագրություն';

  @override
  String get payee => 'Ստացող';

  @override
  String get secret => 'Գաղտնի բանալի';

  @override
  String get show => 'Ցույց տալ';

  @override
  String get hide => 'Թաքցնել';

  @override
  String get otpType => 'Տեսակ';

  @override
  String get otpTimeBased => 'Ըստ ժամանակի';

  @override
  String get otpCounterBased => 'Ըստ հաշվիչի';

  @override
  String get otpDigits => 'Թվանշաններ';

  @override
  String get otpPeriod => 'Յուրաքանչյուր';

  @override
  String get otpCounter => 'Հաշվիչ';

  @override
  String seconds(int seconds) {
    return '$seconds վ';
  }

  @override
  String get matchingId => 'Matching ID';

  @override
  String get confirmationCode => 'Հաստատման կոդ';

  @override
  String get needed => 'Անհրաժեշտ է';

  @override
  String get setupCode => 'Կարգավորման կոդ';

  @override
  String get vendorId => 'Արտադրող';

  @override
  String get productId => 'Արտադրանք';

  @override
  String get discriminator => 'Դիսկրիմինատոր';

  @override
  String get category => 'Կատեգորիա';

  @override
  String get setupId => 'Setup ID';

  @override
  String get gtin => 'GTIN';

  @override
  String get addOn => 'Լրացուցիչ կոդ';

  @override
  String get passenger => 'Ուղևոր';

  @override
  String get date => 'Ամսաթիվ';

  @override
  String get seat => 'Նստատեղ';

  @override
  String get cabin => 'Դաս';

  @override
  String get booking => 'Ամրագրում';

  @override
  String get sequence => 'Հերթական համար';

  @override
  String flightOf(int flight, int count) {
    return 'Չվերթ $flight՝ $count-ից';
  }

  @override
  String get licenseNumber => 'Համար';

  @override
  String get born => 'Ծննդյան ամսաթիվ';

  @override
  String get expires => 'Գործում է մինչև';

  @override
  String get city => 'Քաղաք';

  @override
  String get state => 'Մարզ';

  @override
  String get country => 'Երկիր';

  @override
  String get expired => 'Ժամկետն անցել է';

  @override
  String get makerCode => 'Արտադրողի կոդ';

  @override
  String get modelYear => 'Մոդելային տարի';

  @override
  String get checkDigit => 'Ստուգիչ թվանշան';

  @override
  String get valid => 'Ճիշտ է';

  @override
  String get macAddress => 'MAC';

  @override
  String get channels => 'Ալիքներ';

  @override
  String monthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'jan': 'հնվ',
      'feb': 'փտվ',
      'mar': 'մրտ',
      'apr': 'ապր',
      'may': 'մյս',
      'jun': 'հնս',
      'jul': 'հլս',
      'aug': 'օգս',
      'sep': 'սեպ',
      'oct': 'հոկ',
      'nov': 'նոյ',
      'dec': 'դեկ',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String dayMonth(int day, String month) {
    return '$day $month';
  }

  @override
  String dayMonthYear(int day, String month, int year) {
    return '$day $month, $year թ.';
  }

  @override
  String vinRegion(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'africa': 'Աֆրիկա',
      'asia': 'Ասիա',
      'europe': 'Եվրոպա',
      'northAmerica': 'Հյուսիսային Ամերիկա',
      'oceania': 'Օվկիանիա',
      'southAmerica': 'Հարավային Ամերիկա',
      'other': 'Անհայտ',
    });
    return '$_temp0';
  }

  @override
  String amount(String amount, String currency) {
    return '$amount $currency';
  }

  @override
  String get anyAmount => 'Ցանկացած գումար';

  @override
  String get payerEntersAmount => 'Գումարը մուտքագրում է վճարողը';

  @override
  String get reusable => 'Բազմակի';

  @override
  String get copyIban => 'Պատճենել IBAN-ը';

  @override
  String get copyAccount => 'Պատճենել հաշիվը';

  @override
  String get copyUpiId => 'Պատճենել UPI ID-ն';

  @override
  String get copyPixKey => 'Պատճենել բանալին';

  @override
  String get iban => 'IBAN';

  @override
  String get bic => 'BIC';

  @override
  String get accountNumber => 'Հաշիվ';

  @override
  String get paymentReference => 'Նշանակություն';

  @override
  String get address => 'Հասցե';

  @override
  String get payableBy => 'Վճարող';

  @override
  String get bank => 'Բանկ';

  @override
  String get inn => 'INN';

  @override
  String get kpp => 'KPP';

  @override
  String get upiId => 'UPI ID';

  @override
  String get pixKey => 'PIX բանալի';

  @override
  String get transaction => 'Գործարք';

  @override
  String get variableSymbol => 'Փոփոխական նշան';

  @override
  String get binary => 'Երկուական տվյալներ';

  @override
  String get text => 'Տեքստ';

  @override
  String get batch => 'Խմբաքանակ';

  @override
  String get serial => 'Սերիական համար';

  @override
  String get sscc => 'SSCC';

  @override
  String get quantity => 'Քանակ';

  @override
  String get bestBefore => 'Պիտանի է մինչև';

  @override
  String get loyaltyCard => 'Հավատարմության քարտ';

  @override
  String get cardNumber => 'Քարտի համար';

  @override
  String get accepted => 'Ընդունված է';

  @override
  String get needsAttention => 'Ստուգեք այս կոդը';

  @override
  String get rejected => 'Չի ընդունվել';

  @override
  String checkedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Նշված է՝ $count',
    );
    return '$_temp0';
  }

  @override
  String codesInView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
    );
    return '$_temp0';
  }

  @override
  String get pickCode => 'Ընտրել այս կոդը';

  @override
  String get scanCode => 'Սկանավորել կոդ';

  @override
  String get hintCode => 'Ուղղեք տեսախցիկը կոդին';

  @override
  String get hintQrCode => 'Ուղղեք QR կոդին';

  @override
  String get hintBarcode => 'Ուղղեք շտրիխկոդին';

  @override
  String get hintCloser => 'Մոտեցրեք';

  @override
  String get hintTicket => 'Ուղղեք տոմսին';

  @override
  String get hintDataMatrix => 'Ուղղեք Data Matrix կոդին';

  @override
  String get hintPick => 'Հպեք կոդին';

  @override
  String get hintKiosk => 'Պահեք կոդը տեսախցիկի դիմաց';

  @override
  String get hintVin => 'Դիմապակի կամ դռան սյունակ';

  @override
  String get hintCard => 'Ուղղեք քարտի շտրիխկոդին';

  @override
  String get hintField => 'Ուղղեք կոդին';

  @override
  String get titlePayment => 'Վճարում QR-ով';

  @override
  String get titleTicket => 'Սկանավորեք ձեր տոմսը';

  @override
  String get titleSignIn => 'Սկանավորեք՝ մուտք գործելու համար';

  @override
  String get focusLocked => 'Ֆոկուսը կողպված է';

  @override
  String get unlockFocus => 'Ֆոկուսը և լուսակայումը կողպված են։ Ապակողպել';

  @override
  String get lockFocusOnWindow => 'Կողպել ֆոկուսը պատուհանի վրա';

  @override
  String get settings => 'Կարգավորումներ';

  @override
  String get viewfinder => 'Դիտանի';

  @override
  String guideMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Շարժեք վերև',
      'down': 'Շարժեք ներքև',
      'left': 'Շարժեք ձախ',
      'right': 'Շարժեք աջ',
      'upLeft': 'Շարժեք վերև և ձախ',
      'upRight': 'Շարժեք վերև և աջ',
      'downLeft': 'Շարժեք ներքև և ձախ',
      'downRight': 'Շարժեք ներքև և աջ',
      'other': 'Շարժեք տեսախցիկը',
    });
    return '$_temp0';
  }

  @override
  String get guideHoldStill => 'Պահեք անշարժ';

  @override
  String codeFound(String code) {
    return 'Կոդը գտնվեց՝ $code';
  }
}
