// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'scanner_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class ScannerLocalizationsPt extends ScannerLocalizations {
  ScannerLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get close => 'Fechar o leitor';

  @override
  String get torchOn => 'Ligar a lanterna';

  @override
  String get torchOff => 'Desligar a lanterna';

  @override
  String get switchCamera => 'Trocar de câmera';

  @override
  String get pickImage => 'Ler um código de uma foto';

  @override
  String get zoom => 'Zoom';

  @override
  String get starting => 'Iniciando a câmera…';

  @override
  String get permissionTitle => 'O acesso à câmera está desativado';

  @override
  String get permissionMessage =>
      'Ative o acesso à câmera para este app em Ajustes para ler códigos.';

  @override
  String get unavailableTitle => 'A câmera não está disponível';

  @override
  String get unavailableMessage =>
      'Outro app pode estar usando a câmera, ou este dispositivo não tem uma.';

  @override
  String get inUseMessage =>
      'Outro app está usando a câmera. Feche-o e tente de novo.';

  @override
  String get unsupportedMessage =>
      'O acesso à câmera não está disponível aqui. Na web, a página precisa ser aberta por https.';

  @override
  String get photoFallback => 'Você ainda pode ler um código de uma foto.';

  @override
  String get openSettings => 'Abrir Ajustes';

  @override
  String get tryAgain => 'Tentar de novo';

  @override
  String get choosePhoto => 'Escolher uma foto';

  @override
  String get noCodeInPhoto => 'Nenhum código encontrado nesta foto';

  @override
  String get backToCamera => 'Voltar à câmera';

  @override
  String get backToCodes => 'Voltar aos códigos';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get scanAgain => 'Ler de novo';

  @override
  String get done => 'Concluído';

  @override
  String get scanned => 'Lidos';

  @override
  String get emptyList => 'Os códigos lidos aparecem aqui';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String byteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      one: '$count byte',
    );
    return '$_temp0';
  }

  @override
  String get link => 'Link';

  @override
  String get wifi => 'Rede Wi‑Fi';

  @override
  String get wifiPassword => 'senha no código';

  @override
  String wifiSecurity(String security) {
    String _temp0 = intl.Intl.selectLogic(security, {
      'none': 'Rede aberta',
      'wep': 'WEP',
      'wpa': 'WPA',
      'wpa3': 'WPA3',
      'enterprise': 'Corporativa',
      'other': 'Protegida',
    });
    return '$_temp0';
  }

  @override
  String get contact => 'Contato';

  @override
  String get event => 'Evento';

  @override
  String get email => 'E-mail';

  @override
  String get phone => 'Telefone';

  @override
  String get sms => 'Mensagem de texto';

  @override
  String get location => 'Local';

  @override
  String get gs1 => 'GS1';

  @override
  String get faceTime => 'FaceTime';

  @override
  String get payment => 'Pagamento';

  @override
  String get otp => 'Senha de uso único';

  @override
  String get esim => 'eSIM';

  @override
  String get crypto => 'Pagamento em criptomoeda';

  @override
  String get wifiDevice => 'Dispositivo Wi‑Fi';

  @override
  String get smartHome => 'Dispositivo de casa inteligente';

  @override
  String get boardingPass => 'Cartão de embarque';

  @override
  String get driverLicense => 'Carteira de motorista';

  @override
  String get vehicle => 'Veículo';

  @override
  String get product => 'Produto';

  @override
  String get book => 'Livro';

  @override
  String get organization => 'Empresa';

  @override
  String get jobTitle => 'Cargo';

  @override
  String get website => 'Site';

  @override
  String get note => 'Nota';

  @override
  String get birthday => 'Aniversário';

  @override
  String get eventStart => 'Início';

  @override
  String get eventEnd => 'Fim';

  @override
  String get allDay => 'Dia inteiro';

  @override
  String get eventLocation => 'Local';

  @override
  String get eventDescription => 'Descrição';

  @override
  String get payee => 'Destinatário';

  @override
  String get secret => 'Chave secreta';

  @override
  String get show => 'Mostrar';

  @override
  String get hide => 'Ocultar';

  @override
  String get otpType => 'Tipo';

  @override
  String get otpTimeBased => 'Por tempo';

  @override
  String get otpCounterBased => 'Por contador';

  @override
  String get otpDigits => 'Dígitos';

  @override
  String get otpPeriod => 'A cada';

  @override
  String get otpCounter => 'Contador';

  @override
  String seconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get matchingId => 'Matching ID';

  @override
  String get confirmationCode => 'Código de confirmação';

  @override
  String get needed => 'Necessário';

  @override
  String get setupCode => 'Código de configuração';

  @override
  String get vendorId => 'Fabricante';

  @override
  String get productId => 'Produto';

  @override
  String get discriminator => 'Discriminador';

  @override
  String get category => 'Categoria';

  @override
  String get setupId => 'Setup ID';

  @override
  String get gtin => 'GTIN';

  @override
  String get addOn => 'Complemento';

  @override
  String get passenger => 'Passageiro';

  @override
  String get date => 'Data';

  @override
  String get seat => 'Assento';

  @override
  String get cabin => 'Classe';

  @override
  String get booking => 'Reserva';

  @override
  String get sequence => 'Sequência';

  @override
  String flightOf(int flight, int count) {
    return 'Voo $flight de $count';
  }

  @override
  String get licenseNumber => 'Número';

  @override
  String get born => 'Nascimento';

  @override
  String get expires => 'Validade';

  @override
  String get city => 'Cidade';

  @override
  String get state => 'Estado';

  @override
  String get country => 'País';

  @override
  String get expired => 'Vencido';

  @override
  String get makerCode => 'Código do fabricante';

  @override
  String get modelYear => 'Ano do modelo';

  @override
  String get checkDigit => 'Dígito verificador';

  @override
  String get valid => 'Válido';

  @override
  String get macAddress => 'MAC';

  @override
  String get channels => 'Canais';

  @override
  String monthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'jan': 'jan.',
      'feb': 'fev.',
      'mar': 'mar.',
      'apr': 'abr.',
      'may': 'mai.',
      'jun': 'jun.',
      'jul': 'jul.',
      'aug': 'ago.',
      'sep': 'set.',
      'oct': 'out.',
      'nov': 'nov.',
      'dec': 'dez.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String dayMonth(int day, String month) {
    return '$day de $month';
  }

  @override
  String dayMonthYear(int day, String month, int year) {
    return '$day de $month de $year';
  }

  @override
  String vinRegion(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'africa': 'África',
      'asia': 'Ásia',
      'europe': 'Europa',
      'northAmerica': 'América do Norte',
      'oceania': 'Oceania',
      'southAmerica': 'América do Sul',
      'other': 'Desconhecida',
    });
    return '$_temp0';
  }

  @override
  String amount(String amount, String currency) {
    return '$amount $currency';
  }

  @override
  String get anyAmount => 'Qualquer valor';

  @override
  String get payerEntersAmount => 'O pagador informa o valor';

  @override
  String get reusable => 'Reutilizável';

  @override
  String get copyIban => 'Copiar IBAN';

  @override
  String get copyAccount => 'Copiar conta';

  @override
  String get copyUpiId => 'Copiar UPI ID';

  @override
  String get copyPixKey => 'Copiar chave';

  @override
  String get iban => 'IBAN';

  @override
  String get bic => 'BIC';

  @override
  String get accountNumber => 'Conta';

  @override
  String get paymentReference => 'Referência';

  @override
  String get address => 'Endereço';

  @override
  String get payableBy => 'Pagável por';

  @override
  String get bank => 'Banco';

  @override
  String get inn => 'INN';

  @override
  String get kpp => 'KPP';

  @override
  String get upiId => 'UPI ID';

  @override
  String get pixKey => 'Chave PIX';

  @override
  String get transaction => 'Transação';

  @override
  String get variableSymbol => 'Símbolo variável';

  @override
  String get binary => 'Dados binários';

  @override
  String get text => 'Texto';

  @override
  String get batch => 'Lote';

  @override
  String get serial => 'Nº de série';

  @override
  String get sscc => 'SSCC';

  @override
  String get quantity => 'Quantidade';

  @override
  String get bestBefore => 'Consumir até';

  @override
  String get loyaltyCard => 'Cartão fidelidade';

  @override
  String get cardNumber => 'Número do cartão';

  @override
  String get accepted => 'Aceito';

  @override
  String get needsAttention => 'Verifique este código';

  @override
  String get rejected => 'Não aceito';

  @override
  String checkedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count registrados',
      one: '$count registrado',
    );
    return '$_temp0';
  }

  @override
  String codesInView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count códigos',
      one: '$count código',
    );
    return '$_temp0';
  }

  @override
  String get pickCode => 'Escolher este código';

  @override
  String get scanCode => 'Ler um código';

  @override
  String get hintCode => 'Aponte a câmera para um código';

  @override
  String get hintQrCode => 'Aponte para um QR code';

  @override
  String get hintBarcode => 'Aponte para o código de barras';

  @override
  String get hintCloser => 'Aproxime mais';

  @override
  String get hintTicket => 'Aponte para o ingresso';

  @override
  String get hintDataMatrix => 'Aponte para o Data Matrix';

  @override
  String get hintPick => 'Toque em um código';

  @override
  String get hintKiosk => 'Mostre o código à câmera';

  @override
  String get hintVin => 'Para-brisa ou coluna da porta';

  @override
  String get hintCard => 'Aponte para o código de barras do cartão';

  @override
  String get hintField => 'Aponte para o código';

  @override
  String get titlePayment => 'Pagar com QR';

  @override
  String get titleTicket => 'Leia seu ingresso';

  @override
  String get titleSignIn => 'Leia para entrar';

  @override
  String get focusLocked => 'Foco bloqueado';

  @override
  String get unlockFocus => 'Foco e exposição bloqueados. Desbloquear';

  @override
  String get lockFocusOnWindow => 'Bloquear o foco na janela';

  @override
  String get settings => 'Ajustes';

  @override
  String get viewfinder => 'Visor';

  @override
  String guideMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Mova o aparelho para cima',
      'down': 'Mova o aparelho para baixo',
      'left': 'Mova o aparelho para a esquerda',
      'right': 'Mova o aparelho para a direita',
      'upLeft': 'Mova o aparelho para cima e para a esquerda',
      'upRight': 'Mova o aparelho para cima e para a direita',
      'downLeft': 'Mova o aparelho para baixo e para a esquerda',
      'downRight': 'Mova o aparelho para baixo e para a direita',
      'other': 'Mova o aparelho',
    });
    return '$_temp0';
  }

  @override
  String get guideHoldStill => 'Mantenha o aparelho parado';

  @override
  String codeFound(String code) {
    return 'Código encontrado: $code';
  }
}
