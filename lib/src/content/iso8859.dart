// The ISO 8859 parts an EPC QR code may name on its third line (EPC069-12),
// besides UTF-8 and ISO 8859-1, which Dart decodes itself.

/// Text from [bytes] in ISO 8859-[part]: 2, 4, 5, 7, 10 or 15; `null` for
/// another part. Bytes below 0xA0 are the same code points (ASCII and the
/// C1 controls); one the part leaves undefined becomes U+FFFD.
String? decodeIso8859(List<int> bytes, int part) {
  final String? table = switch (part) {
    2 => _iso8859_2,
    4 => _iso8859_4,
    5 => _iso8859_5,
    7 => _iso8859_7,
    10 => _iso8859_10,
    15 => _iso8859_15,
    _ => null,
  };
  if (table == null) {
    return null;
  }
  final StringBuffer out = StringBuffer();
  for (final int b in bytes) {
    if (b < 0xA0) {
      out.writeCharCode(b);
    } else {
      out.write(table[b - 0xA0]);
    }
  }
  return out.toString();
}

// Bytes 0xA0 to 0xFF of each part.

// ISO 8859-2, Latin-2, Central European.
const String _iso8859_2 =
    '\u00A0Ą˘Ł¤ĽŚ§¨ŠŞŤŹ\u00ADŽŻ°ą˛ł´ľśˇ¸šşťź˝žżŔÁÂĂÄĹĆÇČÉĘËĚÍÎĎĐŃŇÓÔŐÖ×ŘŮÚŰÜÝŢßŕáâăäĺćçčéęëěíîďđńňóôőö÷řůúűüýţ˙';

// ISO 8859-4, Latin-4, Baltic.
const String _iso8859_4 =
    '\u00A0ĄĸŖ¤ĨĻ§¨ŠĒĢŦ\u00ADŽ¯°ą˛ŗ´ĩļˇ¸šēģŧŊžŋĀÁÂÃÄÅÆĮČÉĘËĖÍÎĪĐŅŌĶÔÕÖ×ØŲÚÛÜŨŪßāáâãäåæįčéęëėíîīđņōķôõö÷øųúûüũū˙';

// ISO 8859-5, Cyrillic.
const String _iso8859_5 =
    '\u00A0ЁЂЃЄЅІЇЈЉЊЋЌ\u00ADЎЏАБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдежзийклмнопрстуфхцчшщъыьэюя№ёђѓєѕіїјљњћќ§ўџ';

// ISO 8859-7, Greek.
const String _iso8859_7 =
    '\u00A0‘’£€₯¦§¨©ͺ«¬\u00AD\uFFFD―°±²³΄΅Ά·ΈΉΊ»Ό½ΎΏΐΑΒΓΔΕΖΗΘΙΚΛΜΝΞΟΠΡ\uFFFDΣΤΥΦΧΨΩΪΫάέήίΰαβγδεζηθικλμνξοπρςστυφχψωϊϋόύώ\uFFFD';

// ISO 8859-10, Latin-6, Nordic.
const String _iso8859_10 =
    '\u00A0ĄĒĢĪĨĶ§ĻĐŠŦŽ\u00ADŪŊ°ąēģīĩķ·ļđšŧž―ūŋĀÁÂÃÄÅÆĮČÉĘËĖÍÎÏÐŅŌÓÔÕÖŨØŲÚÛÜÝÞßāáâãäåæįčéęëėíîïðņōóôõöũøųúûüýþĸ';

// ISO 8859-15, Latin-9, Western European with the euro sign.
const String _iso8859_15 =
    '\u00A0¡¢£€¥Š§š©ª«¬\u00AD®¯°±²³Žµ¶·ž¹º»ŒœŸ¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõö÷øùúûüýþÿ';
