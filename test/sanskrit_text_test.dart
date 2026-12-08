import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/widgets/sanskrit_text.dart';

void main() {
  test('splits a half-verse at the space between its padas', () {
    expect(splitPadas('धर्मक्षेत्रे कुरुक्षेत्रे समवेता युयुत्सवः।'), [
      'धर्मक्षेत्रे कुरुक्षेत्रे',
      'समवेता युयुत्सवः।',
    ]);
    expect(splitPadas('तत्रापश्यत्स्थितान्पार्थः पितॄनथ पितामहान्।'), [
      'तत्रापश्यत्स्थितान्पार्थः',
      'पितॄनथ पितामहान्।',
    ]);
  });

  test('breaks a compound with no space after the dead consonant', () {
    expect(splitPadas('आचार्यान्मातुलान्भ्रातॄन्पुत्रान्पौत्रान्सखींस्तथा॥'), [
      'आचार्यान्मातुलान्भ्रातॄन्',
      'पुत्रान्पौत्रान्सखींस्तथा॥',
    ]);
  });

  test('works for Bengali script', () {
    final parts = splitPadas('তত্রাপশ্যৎস্থিতান্পার্থঃ পিতৄনথ পিতামহান্।');
    expect(parts, ['তত্রাপশ্যৎস্থিতান্পার্থঃ', 'পিতৄনথ পিতামহান্।']);
  });

  test('leaves a line that is already one pada alone', () {
    expect(splitPadas('पश्यामि देवांस्तव देव देहे'), [
      'पश्यामि देवांस्तव देव देहे',
    ]);
  });
}
