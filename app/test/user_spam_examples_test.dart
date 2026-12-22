import 'package:flutter_test/flutter_test.dart';

import '../lib/risk/risk_assessor.dart';

void main() {
  const examples = <String>[
    '[TEST-SPAM] Urgent: Aapka [BRAND] KYC expire ho gaya hai. Account block hone se bachane ke liye abhi update karein: [FAKE-LINK]',
    '[TEST-SPAM] Dear customer, aapka [BRAND] netbanking aaj raat band ho jayega. Turant PAN verify karein: [FAKE-LINK]',
    '[TEST-SPAM] Alert: Aapke [BRAND] account mein suspicious login hua hai. Abhi check karein warna account freeze hoga: [FAKE-LINK]',
    '[TEST-SPAM] Aapke [BRAND] reward points INR 4,500 aaj expire ho rahe hain. Cash redeem karne ke liye click karein: [FAKE-LINK]',
    '[TEST-SPAM] Final Notice: Aapka [BRAND] debit card block kar diya gaya hai. Chalu karne ke liye call karein [FAKE-PHONE]',
    '[TEST-SPAM] Aapka UPI ID temporary hold par hai. Verification complete karne ke liye yahan click karein: [FAKE-LINK]',
    '[TEST-SPAM] Badhai ho! Aapko [BRAND] ki taraf se INR 1,00,000 ka pre-approved loan mila hai. Abhi apply karein: [FAKE-LINK]',
    '[TEST-SPAM] Galti se aapke number par INR 5,000 transfer ho gaye hain. Please wapas bhej dein ya is link par check karein: [FAKE-LINK]',
    '[TEST-SPAM] Aapke account se INR 19,999 debit hone ki request aayi hai. Cancel karne ke liye turant dabayein: [FAKE-LINK]',
    '[TEST-SPAM] KYC update pending hai! Aaj sham 5 baje tak link open karke details bharein: [FAKE-LINK]',
    '[TEST-SPAM] Bijli Bill Alert: Aapka pichla bill update nahi hua hai, aaj raat 9 baje light kat jayegi. Turant sampark karein [FAKE-PHONE]',
    '[TEST-SPAM] Traffic Challan Notice: Gaadi number XX00XX0000 par INR 2,000 ka fine pending hai. Online bharein: [FAKE-LINK]',
    '[TEST-SPAM] Income Tax Refund: Aapka INR 14,800 ka refund approve ho gaya hai. Bank details submit karein: [FAKE-LINK]',
    '[TEST-SPAM] Gas Subsidy Update: Aapki LPG subsidy ruk gayi hai. Phir se shuru karne ke liye e-KYC karein: [FAKE-LINK]',
    '[TEST-SPAM] Aapka SIM card aaj band ho jayega kyunki verification adhura hai. Abhi call karein [FAKE-PHONE]',
    '[TEST-SPAM] Sarkari Yojana: Har mahine INR 3,000 pane ke liye aaj hi apna naam register karein: [FAKE-LINK]',
    '[TEST-SPAM] Water Supply Notice: Pending bill ki wajah se kal subah pani ka connection kaat diya jayega. Pay karein: [FAKE-LINK]',
    '[TEST-SPAM] Fastag Alert: Aapka Fastag blacklist hone wala hai. Balance update karne ke liye click karein: [FAKE-LINK]',
    '[TEST-SPAM] Ration Card Update: Apne parivar ka naam list mein check karne ke liye yahan click karein: [FAKE-LINK]',
    '[TEST-SPAM] Parcel Customs: Aapka videsh se aaya gift customs mein ruka hai. INR 500 fee jama karein: [FAKE-LINK]',
    '[TEST-SPAM] Ghar baithe roz INR 3,000 se 7,000 kamayein! Sirf mobile se part-time kaam karein. WhatsApp karein: [FAKE-PHONE]',
    '[TEST-SPAM] Hiring Alert: [BRAND] mein data entry ka kaam khali hai. Koi degree nahi chahiye, aaj hi join karein: [FAKE-LINK]',
    '[TEST-SPAM] Sirf YouTube videos like karke roz INR 1,500 kamayein. Payment direct UPI mein! Link: [FAKE-LINK]',
    '[TEST-SPAM] Work From Home: Roz 2 ghante kaam karke mahine ke INR 45,000 tak kamayein. Apply karein: [FAKE-LINK]',
    '[TEST-SPAM] Aapka resume select ho gaya hai! Online typing job ke liye abhi registration karein: [FAKE-LINK]',
    '[TEST-SPAM] Trading Tip: Hamare VIP group se judkar apna paisa 15 din mein double karein. Free join karein: [FAKE-LINK]',
    '[TEST-SPAM] Extra Income: Bina kisi investment ke daily earning shuru karein. Details ke liye yahan dekhein: [FAKE-LINK]',
    '[TEST-SPAM] Freelance Payment: Aapka pending payout INR 8,500 ready hai. Claim karne ke liye click karein: [FAKE-LINK]',
    '[TEST-SPAM] Amazon/Flipkart review task karke har task par INR 200 kamayein. Turant message karein: [FAKE-PHONE]',
    '[TEST-SPAM] Student Offer: Pocket money kamane ka sunehra mauka, roz INR 1,000 pakka! Link: [FAKE-LINK]',
    '[TEST-SPAM] Badhai ho! Aapka mobile number lucky draw mein select hua hai. INR 25 Lakh jeetne ke liye call karein [FAKE-PHONE]',
    '[TEST-SPAM] Dhamaka Offer: Sirf aaj ke liye branded smartphone jeetne ka mauka! Apna gift claim karein: [FAKE-LINK]',
    '[TEST-SPAM] Aapko mila hai INR 5,000 ka free shopping voucher! Expire hone se pehle use karein: [FAKE-LINK]',
    '[TEST-SPAM] Festive Sale: 90% discount par electronics kharidein, stock sirf 10 minute ke liye bacha hai: [FAKE-LINK]',
    '[TEST-SPAM] Spin & Win: Ek baar wheel ghumayein aur turant cashback payein apne bank account mein: [FAKE-LINK]',
    '[TEST-SPAM] Free Recharge: Sabhi users ko mil raha hai 3 mahine ka free data recharge! Abhi activate karein: [FAKE-LINK]',
    '[TEST-SPAM] Aapka order #0000 deliver nahi ho paya kyunki address galat tha. Naya address dalein: [FAKE-LINK]',
    '[TEST-SPAM] Mystery Box: Sirf INR 99 mein payein INR 10,000 tak ka guaranteed gift! Order karein: [FAKE-LINK]',
    '[TEST-SPAM] KBC Lucky Winner: Aapki lottery lag gayi hai! Paisa lene ke liye manager se baat karein: [FAKE-PHONE]',
    '[TEST-SPAM] Cashback Alert: Aapke wallet mein INR 2,499 cashback credit hone wala hai. Accept karein: [FAKE-LINK]',
    '[TEST-SPAM] Bhai, is photo mein tu hai kya? Sab group mein share kar rahe hain, jaldi dekh: [FAKE-LINK]',
    '[TEST-SPAM] Arre suno, tumhara parcel gate par aaya hai, delivery boy ka number yahan hai: [FAKE-LINK]',
    '[TEST-SPAM] Aapka_Acc0unt_Bl0ck h0ne wala hai. Turant_KYC_Update karein -> [FAKE-LINK]',
    '[TEST-SPAM] Hi, main tumhe jaanta hoon, tumhari ek purani video mili hai yahan dekho: [FAKE-LINK]',
    '[TEST-SPAM] Zaroori Suchna: Aapke naam par ek court notice jaari hua hai. Copy download karein: [FAKE-LINK]',
    '[TEST-SPAM] Meri tabiyat kharab hai, please is number par turant INR 2,000 bhej do, kal wapas kar dunga: [FAKE-PHONE]',
    '[TEST-SPAM] Tumhare phone mein 5 virus aa gaye hain! Data bachane ke liye abhi clean karein: [FAKE-LINK]',
    '[TEST-SPAM] Shaadi ka card bheja hai, is file ko open karke date dekh lena: [FAKE-LINK]',
    '[TEST-SPAM] Aapki call recording leak ho rahi hai, turant setting band karein yahan se: [FAKE-LINK]',
    '[TEST-SPAM] Last Warning: Aaj sham tak payment nahi ki toh legal action liya jayega. Contact: [FAKE-PHONE]',
  ];

  test(
    'all 50 supplied suspicious-message examples warn in the client risk engine',
    () {
      final assessor = RiskAssessor();
      final missed = <int>[];

      for (var index = 0; index < examples.length; index++) {
        final result = assessor.assess(examples[index], language: 'Hinglish');
        if (result.verdict == RiskVerdict.green) {
          missed.add(index + 1);
        }
      }

      expect(
        missed,
        isEmpty,
        reason: 'Green verdicts for example numbers: $missed',
      );
    },
  );
}
