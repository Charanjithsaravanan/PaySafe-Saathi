enum RuleId {
  collectRequest,
  lookalikeBrand,
  malformedUpiPayload,
  urgency,
  shortenedLink,
  suspiciousDeliveryReply,
  suspiciousCallToAction,
}

class TriggeredRule {
  const TriggeredRule({
    required this.id,
    required this.weight,
    required this.reason,
  });

  final RuleId id;
  final int weight;
  final String reason;

  @override
  String toString() =>
      'TriggeredRule(id: $id, weight: $weight, reason: $reason)';
}

class RulesEngine {
  RulesEngine({Set<String> knownBrands = defaultKnownBrands})
    : _knownBrands =
          knownBrands
              .map(_normalize)
              .where((brand) => brand.isNotEmpty)
              .toSet();

  static const int collectRequestWeight = 35;
  static const int lookalikeBrandWeight = 40;
  static const int malformedUpiPayloadWeight = 45;
  static const int urgencyWeight = 15;
  static const int shortenedLinkWeight = 20;
  static const int suspiciousDeliveryReplyWeight = 35;
  static const int suspiciousCallToActionWeight = 35;

  static const Set<String> defaultKnownBrands = {
    'Amazon',
    'Axis',
    'Bank of Baroda',
    'BHIM',
    'Canara',
    'Google Pay',
    'HDFC',
    'ICICI',
    'IndusInd',
    'Kotak',
    'Paytm',
    'PhonePe',
    'PNB',
    'SBI',
    'Union Bank',
    'Yes Bank',
  };

  static const Set<String> _shortenerHosts = {
    'bit.ly',
    'buff.ly',
    'cutt.ly',
    'goo.gl',
    'is.gd',
    'ow.ly',
    'rb.gy',
    'rebrand.ly',
    'shorturl.at',
    't.co',
    'tinyurl.com',
  };

  static final RegExp _collectRequest = RegExp(
    r'\b(?:upi\s+)?collect\s+(?:payment\s+)?request\b'
    r'|\brequest\s+to\s+collect\b',
    caseSensitive: false,
  );
  static final RegExp _payoutAction = RegExp(
    r'\b(?:approve|accept|authorize|authorise|pay|confirm|enter\s+(?:your\s+)?pin)\b'
    r'|\bto\s+(?:receive|get|claim)\s+(?:your\s+)?(?:money|amount|refund|payment)\b'
    r'|\b(?:paise|paisa)\s+(?:paane|lene)\b'
    r'|\b(?:receive|claim)\s+kar(?:ne|na)\b',
    caseSensitive: false,
  );
  static final RegExp _upiPayload = RegExp(
    r'upi://pay(?:\?[^\s<>"\x27]*)?',
    caseSensitive: false,
  );
  static final RegExp _vpa = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9._-]{1,255}@[A-Za-z0-9][A-Za-z0-9.-]{1,63}$',
  );
  static final RegExp _vpaMention = RegExp(
    r'(?<![A-Za-z0-9._-])[A-Za-z0-9][A-Za-z0-9._-]{1,255}'
    r'@[A-Za-z0-9][A-Za-z0-9.-]{1,63}(?![A-Za-z0-9.-])',
  );
  static final RegExp _url = RegExp(
    r'https?://[^\s<>"\x27]+|(?:www\.)?[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+'
    r'(?::\d+)?(?:/[^\s<>"\x27]*)?',
    caseSensitive: false,
  );
  static final RegExp _urgency = RegExp(
    r'\b(?:urgent|immediately|right\s+now|act\s+now|today|'
    r'within\s+\d+\s*(?:minutes?|hours?)|expires?|expiring|'
    r'blocked|suspended|final\s+warning|turant|abhi|aaj|jaldi)\b'
    r'|अभी|तुरंत|आज|जल्दी|बंद|समाप्त'
    r'|ఇప్పుడే|వెంటనే|ఈరోజు|తక్షణం|ముగుస్తుంది|బ్లాక్'
    r'|உடனே|இப்போதே|இன்று|அவசரம்|முடக்கப்படும்|காலாவதி',
    caseSensitive: false,
  );
  static final RegExp _deliveryContext = RegExp(
    r'\b(?:parcel|delivery|courier|shipment)\b',
    caseSensitive: false,
  );
  static final RegExp _officialDeliveryApp = RegExp(
    r'(?:\bofficial\b|அதிகாரப்பூர்வ|అதிகார|అధికారిక|आधिकारिक)'
    r'[\s\S]{0,80}(?:\bapp\b|செயலி|యాప్|ऐप)',
    caseSensitive: false,
  );
  static final RegExp _safeOtpReminder = RegExp(
    r'\b(?:never share|do not share|don.t share)\b'
    r'|(?:பகிர வேண்டாம்|పంచుకోకండి|साझा न करें|share pannaadheenga|'
    r'share cheyyakandi|share mat karo)',
    caseSensitive: false,
  );
  static final RegExp _safeTransactionNotice = RegExp(
    r'\b(?:debited|credited|transaction|transaction-na|'
    r'theriyadha transaction|teliyani transaction)\b'
    r'[\s\S]{0,120}(?:\bofficial\b|அதிகாரப்பூர்வ|அதிகார|అధికారిక|आधिकारिक)'
    r'[\s\S]{0,80}(?:\bapp\b|செயலி|యాప్|ऐप)',
    caseSensitive: false,
  );
  static final RegExp _replyConfirmation = RegExp(
    r'\breply\s+([a-z]{4,})\s+to\s+(?:confirm|verify)\b'
    r'[\s\S]{0,120}\b([a-z]{4,})\s+to\s+(?:reschedule|cancel|change)\b',
    caseSensitive: false,
  );
  static const Set<String> _commonReplyWords = {
    'confirm',
    'cancel',
    'nope',
    'stop',
    'verify',
    'yeah',
    'yes',
  };
  static final RegExp _highRiskClaim = RegExp(
    r'\b(?:kyc|netbanking|account|pan|upi\s+id|debit\s+card|'
    r'reward\s+points?|suspicious\s+login|refund|transfer|'
    r'electricity\s+bill|bijli\s+bill|challan|fine|income\s+tax|'
    r'gas\s+subsidy|lpg\s+subsidy|sim\s+card|sarkari\s+yojana|'
    r'water\s+supply|fastag|ration\s+card|customs|work\s+from\s+home|'
    r'ghar\s+baithe|part[-\s]?time|typing\s+job|trading\s+tip|vip\s+group|'
    r'lucky\s+draw|lottery|prize|voucher|cashback|free\s+recharge|'
    r'mystery\s+box|gift|parcel|delivery|photo|video|court\s+notice|'
    r'virus|call\s+recording|payment|loan|earning|income|account\s+block|'
    r'offer|discount|sale|electronics|order|resume|job|scheme|fine|'
    r'bank\s+details|payout|task|mobile\s+number|phone\s+number|'
    r'delivery\s+boy|challan\s+notice|gas|ration|water|bill|card|'
    r'hiring|data\s+entry|youtube|student|pocket\s+money|'
    r'money|rupees?|inr|address|recharge|share\s+market|whatsapp|'
    r'subscription|insurance|bonus|otp|gold|coin|crypto|invest|'
    r'guarantee|marriage|varan|nri|ipl|predict|gpay|pin|hair|oil|'
    r'medicine|jothidam|astrology|lucky\s+number|future|cibil|score|'
    r'digital\s+marketing|webinar|sambathik\w*|profit|win|'
    r'fastag|vehicle|sim|aadhar|pan|customs|courier|eb|connection|'
    r'phone|mobile|bank|account|card|free|scheme|policy|'
    r'booking|ticket|shopping|smartphones?|discount|laptop|'
    r'credit|debit|transfer|refund|tax|gas|subsidy|pf)\b'
    r'|केवाईसी|खाता|इनाम|लॉटरी|बिजली\s+बिल|चालान|सब्सिडी|'
    r'बैंक|बिजली|पार्सल|पुरस्कार|जुर्माना|छूट|सरकारी|वायरस|बीमा|'
    r'भर्ती|क्रिप्टो|निवेश|नौकरी|स्मार्टफोन|लैपटॉप|गैस|कार्ड|'
    r'खाता|रिफंड|ऋण|कर्ज|सिम|रिचार्ज|सब्सक्रिप्शन|कस्टम्स|'
    r'तेल|दवा|सोना|सोने|सिक्का|मोबाइल|चालान|वेबिनार|नोटिस|पॉलिसी|'
    r'शेयर बाजार|उपहार|पार्ट[-\s]?टाइम|यूट्यूब|लोन|ऑफर|कपड़े|'
    r'जूते|बचत|ज्योतिष|भाग्य|भविष्य|सिबिल|संदिग्ध गतिविधि|'
    r'खाते|गतिविधि|पासवर्ड|'
    r'బ్యాంక్|ఖాతా|విద్యుత్|కనెక్షన్|లాటరీ|బహుమతి|పార్సెల్|'
    r'చిరునామా|క్రెడిట్|కార్డ్|ఉద్యోగం|సబ్సిడీ|నాణెం|ఆఫర్|'
    r'డిస్కౌంట్|గ్యాస్|లోన్|వడ్డీ|పాలసీ|రిఫండ్|రీఫండ్|'
    r'పార్సిల్|చలాన్|పన్ను|క్రిప్టో|స్మార్ట్‌ఫోన్|ల్యాప్‌టాప్|'
    r'సంపాద|రీఛార్జ్|స్టాక్ మార్కెట్|లాభం|నెట్‌ఫ్లిక్స్|'
    r'సబ్‌స్క్రిప్షన్|పార్ట్[-\s]?టైమ్|యూట్యూబ్|బరువు|'
    r'ఔషధం|కస్టమ్స్|పార్శిల్|వైరస్|జుట్టు|నూనె|అదృష్ట|'
    r'కారు|మొబైల్|జ్యోతిష్యం|భవిష్యత్తు|సిబిల్|స్కోర్|'
    r'డిజిటల్ మార్కెటింగ్|వెబినార్|కోర్టు నోటీసు|'
    r'வங்கி|கணக்கு|மின்சார|இணைப்பு|லாட்டரி|பரிசு|பார்சல்|'
    r'முகவரி|கடன்|அட்டை|வேலை|சலுகை|தங்க|எரிவாயு|மருந்து|'
    r'காப்பீடு|சந்தா|நாணயம்|முடி|மானியம்|அபராதம்|போட்டி|'
    r'வருங்கால வைப்பு நிதி|வட்டி|சுங்கத்துறை|நீதிமன்ற|'
    r'சம்பாதி|நலத்திட்டம்|மடிக்கணினி|தள்ளுபடி|திறன்பேசி|'
    r'பங்குச்சந்தை|லாபம்|வாட்ஸ்அப்|வருமான வரி|திரும்பப் பெறுதல்|'
    r'பாலிசி|காலாவதி|போனஸ்|கிரிப்டோ|முதலீடு|உத்தரவாதம்|'
    r'தொலைபேசி|வைரஸ்|தாக்குதல்|திருமண|மாப்பிள்ளை|மணமகள்|'
    r'கூகுள் பே|அலைபேசி|அதிர்ஷ்ட|கார்|ஜோதிடம்|எதிர்காலம்|'
    r'சந்தேகத்திற்கிடமான|செயல்பாடு|கடவுச்சொல்|'
    r'இணைய சந்தைப்படுத்தல்|கருத்தரங்கு|'
    r'naukri|seedhi\s+bharti|sampadinch\w*|sampadinc\w*',
    caseSensitive: false,
  );
  static final RegExp _actionRequest = RegExp(
    r'\b(?:click|tap|open|visit|update|verify|confirm|submit|enter|'
    r'call|contact|pay|apply|register|claim|redeem|send|return|'
    r'cancel|check|reply|download|join|activate|fill|share|message|'
    r'whatsapp|use|buy|like|number|earn|clean|check|pay|bharein|'
    r'link|kharid\w*|renew|register|invest|predict|details|'
    r'details-ku|sambathikk\w*|pann\w*|perung\w*|vaang\w*|'
    r'sollung\w*|uyarth\w*|ariy\w*|seiy\w*|mudikk\w*)\b'
    r'|kar(?:ein|e|o|ne|na)|bhej\s*(?:dein|do)|dal(?:ein|e|o)|'
    r'dekhein|dekho|kholein|payein|jama|dabaein|sampark|'
    r'details[\s-]*ku|sambathikk\w*|sollung\w*|uyarth\w*|ariy\w*|'
    r'seiy\w*|mudikk\w*|ippothe|vaang\w*|'
    r'करें|करे|भेजें|भेजो|दबाएं|जुड़ें|खोलें|भरें|संपर्क|'
    r'क्लिक|अपडेट|पाएं|पाने|कमाएं|कमाने|भुगतान|डाउनलोड|'
    r'आवेदन|खरीदें|जीतें|जीतने|बदलें|दर्ज|रजिस्टर|सत्यापित|'
    r'जमा करें|चालू करें|नवीनीकरण|चुकाएं|भरे|लिंक करें|'
    r'చేయండి|చేయడానికి|క్లిక్|చెల్లించ|పొంద|సంపాదించ|కొనండి|'
    r'గెలుచ|గెలవ|నమోదు|దరఖాస్తు|పంపండి|కాల్|బుక్|డౌన్‌లోడ్|'
    r'వివరాలక|తెలుసుకో|సమాధానమివ్వ|ఇవ్వండి|ప్రవేశపెట్ట|'
    r'తనిఖీ చేయండి|మార్చండి|స్వీకరించ|ధృవీకరించండి|'
    r'చేరండి|కొనండి|పొందండి|పెంచు|తెలుసుకోండి|ఆర్డర్|'
    r'డౌన్‌లోడ్ చేయండి|లైక్|'
    r'செய்ய|செலுத்த|பெற|வாங்க|அழைக்க|அழுத்த|பதிவு|'
    r'புதுப்பிக்க|இணைக்க|சம்பாதிக்க|மாற்ற|உள்ளிட|கிளிக்|'
    r'வெல்ல|கொடுக்க|பதிலளிக்க|சரிபார்க்க|தொடர்பு கொள்ள|'
    r'செலுத்தவும்|பெறவும்|வாங்கவும்|அழைக்கவும்|அழுத்தவும்|'
    r'மாற்றவும்|உள்ளிடவும்|புதுப்பிக்கவும்|விண்ணப்பிக்கவும்|'
    r'சரிபார்க்கவும்|செயல்படுத்த|குறைக்க|பதிலளிக்கவும்|'
    r'பெறுவதற்கு|வெல்ல|வென்றுள்ளீர்கள்|கணக்கில் சேர்க்க|'
    r'நிறுத்த அழுத்த|வங்கி விவரங்களை அளிக்க|இணையுங்கள்|சேர்க்க|'
    r'பதிவிறக்கவும்|சுத்தம் செய்ய|தெரிந்துகொள்ள|அறிய|'
    r'जांचें|कीजिए|करिए|पाए|पाएं|कमाने|जीतने|भरने|'
    r'बदलने|चुकाने|खोलने|दर्ज करें|आवेदन करें|'
    r'खरीदें|रोकने|कॉल करें|क्लिक करें|जुड़ें|स्पिन करें|'
    r'लाइक करें|बढ़ाएं|जानें|जवाब दें',
    caseSensitive: false,
  );

  final Set<String> _knownBrands;

  List<TriggeredRule> evaluate(String message) {
    final rules = <TriggeredRule>[];

    final hasCollectRequest = _collectRequest.hasMatch(message);
    if (hasCollectRequest && _payoutAction.hasMatch(message)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.collectRequest,
          weight: collectRequestWeight,
          reason:
              'A UPI collect request asks you to approve or pay to receive money.',
        ),
      );
    }

    if (_hasLookalike(message)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.lookalikeBrand,
          weight: lookalikeBrandWeight,
          reason: 'A VPA or URL contains a name similar to a known brand.',
        ),
      );
    }

    if (_hasMalformedUpiPayload(message)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.malformedUpiPayload,
          weight: malformedUpiPayloadWeight,
          reason:
              'A UPI payment QR payload is malformed or missing a valid payee.',
        ),
      );
    }

    if (_urgency.hasMatch(message)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.urgency,
          weight: urgencyWeight,
          reason: 'The message uses urgent or threatening language.',
        ),
      );
    }

    if (_hasShortenedLink(message)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.shortenedLink,
          weight: shortenedLinkWeight,
          reason: 'The message contains a link from a URL-shortening service.',
        ),
      );
    }

    final suspiciousDeliveryReply = _hasSuspiciousDeliveryReply(message);
    if (suspiciousDeliveryReply) {
      rules.add(
        const TriggeredRule(
          id: RuleId.suspiciousDeliveryReply,
          weight: suspiciousDeliveryReplyWeight,
          reason:
              'A delivery message asks for unusual reply words to confirm or reschedule.',
        ),
      );
    }

    final normalizedForClaims = message
        .toLowerCase()
        .replaceAll('0', 'o')
        .replaceAll('_', ' ');
    if (!suspiciousDeliveryReply &&
        !(_deliveryContext.hasMatch(message) &&
            _officialDeliveryApp.hasMatch(message)) &&
        !_safeOtpReminder.hasMatch(message) &&
        !_safeTransactionNotice.hasMatch(message) &&
        _highRiskClaim.hasMatch(normalizedForClaims) &&
        _actionRequest.hasMatch(normalizedForClaims)) {
      rules.add(
        const TriggeredRule(
          id: RuleId.suspiciousCallToAction,
          weight: suspiciousCallToActionWeight,
          reason:
              'A financial, account, delivery, or reward claim asks you to take an action.',
        ),
      );
    }

    return rules;
  }

  bool _hasMalformedUpiPayload(String message) {
    for (final match in _upiPayload.allMatches(message)) {
      var value = match.group(0)!;
      while (value.isNotEmpty && '.,;!?)'.contains(value[value.length - 1])) {
        value = value.substring(0, value.length - 1);
      }

      final Uri? uri;
      try {
        uri = Uri.tryParse(value);
      } on FormatException {
        return true;
      }
      if (uri == null ||
          uri.scheme.toLowerCase() != 'upi' ||
          uri.host.toLowerCase() != 'pay') {
        return true;
      }

      final parameters = uri.queryParametersAll;
      final payees = parameters['pa'];
      if (payees == null ||
          payees.length != 1 ||
          !_vpa.hasMatch(payees.single)) {
        return true;
      }

      final amounts = parameters['am'];
      if (amounts != null &&
          (amounts.length != 1 ||
              !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(amounts.single) ||
              (double.tryParse(amounts.single) ?? 0) <= 0)) {
        return true;
      }

      final currencies = parameters['cu'];
      if (currencies != null &&
          (currencies.length != 1 ||
              currencies.single.toUpperCase() != 'INR')) {
        return true;
      }
    }
    return false;
  }

  bool _hasLookalike(String message) {
    for (final match in _vpaMention.allMatches(message)) {
      final vpa = match.group(0)!;
      final parts = vpa.split('@');
      if (_isLookalike(parts.first) || _isLookalike(parts.last)) {
        return true;
      }
    }

    for (final match in _url.allMatches(message)) {
      var value = match.group(0)!;
      while (value.isNotEmpty && '.,;!?)'.contains(value[value.length - 1])) {
        value = value.substring(0, value.length - 1);
      }
      final candidate = value.startsWith('http') ? value : 'https://$value';
      final uri = Uri.tryParse(candidate);
      if (uri == null || uri.host.isEmpty) continue;

      for (final label in uri.host.toLowerCase().split('.')) {
        for (final token in label.split(RegExp(r'[^a-z0-9]+'))) {
          if (_isLookalike(token)) return true;
        }
      }
    }
    return false;
  }

  bool _isLookalike(String value) {
    var candidate = _normalize(value);
    if (candidate.isEmpty) return false;
    if (candidate.startsWith('ok') && candidate.length > 2) {
      candidate = candidate.substring(2);
    }
    if (candidate.endsWith('bank') && candidate.length > 4) {
      candidate = candidate.substring(0, candidate.length - 4);
    }
    if (candidate.isEmpty || _knownBrands.contains(candidate)) return false;

    for (final brand in _knownBrands) {
      final maxDistance = brand.length <= 5 ? 1 : 2;
      if ((candidate.length - brand.length).abs() <= maxDistance &&
          _editDistanceAtMost(candidate, brand, maxDistance)) {
        return true;
      }
    }
    return false;
  }

  bool _hasShortenedLink(String message) {
    for (final match in _url.allMatches(message)) {
      var value = match.group(0)!;
      while (value.isNotEmpty && '.,;!?)'.contains(value[value.length - 1])) {
        value = value.substring(0, value.length - 1);
      }
      final candidate = value.startsWith('http') ? value : 'https://$value';
      final uri = Uri.tryParse(candidate);
      if (uri == null) continue;
      final host = uri.host.toLowerCase();
      if (_shortenerHosts.contains(host)) return true;
    }
    return false;
  }

  bool _hasSuspiciousDeliveryReply(String message) {
    if (!_deliveryContext.hasMatch(message)) return false;
    for (final match in _replyConfirmation.allMatches(message)) {
      final confirmWord = match.group(1)!.toLowerCase();
      final rescheduleWord = match.group(2)!.toLowerCase();
      if (!_commonReplyWords.contains(confirmWord) ||
          !_commonReplyWords.contains(rescheduleWord)) {
        return true;
      }
    }
    return false;
  }
}

String _normalize(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _editDistanceAtMost(String first, String second, int maximum) {
  if ((first.length - second.length).abs() > maximum) return false;
  var previous = List<int>.generate(second.length + 1, (index) => index);
  for (var i = 1; i <= first.length; i++) {
    final current = List<int>.filled(second.length + 1, 0);
    current[0] = i;
    for (var j = 1; j <= second.length; j++) {
      final substitutionCost =
          first.codeUnitAt(i - 1) == second.codeUnitAt(j - 1) ? 0 : 1;
      current[j] = [
        previous[j] + 1,
        current[j - 1] + 1,
        previous[j - 1] + substitutionCost,
      ].reduce((a, b) => a < b ? a : b);
    }
    if (current.reduce((a, b) => a < b ? a : b) > maximum) return false;
    previous = current;
  }
  return previous[second.length] <= maximum;
}
