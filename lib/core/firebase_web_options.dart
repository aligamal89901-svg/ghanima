import 'package:firebase_core/firebase_core.dart';

/// إعدادات تطبيق الويب المسجّل في مشروع فايربيس ghanima-3b45f.
///
/// القيم هنا عامة بطبيعتها (تُشحن داخل أي تطبيق ويب) وليست أسراراً؛
/// الحماية الفعلية تأتي من قواعد الوصول وقائمة النطاقات المصرّح بها في فايربيس.
class FirebaseWebOptions {
  FirebaseWebOptions._();

  static const FirebaseOptions current = FirebaseOptions(
    apiKey: 'AIzaSyBS4KIk3Jvp104nyRW5FLRoaw9bI6f_A30',
    authDomain: 'ghanima-3b45f.firebaseapp.com',
    projectId: 'ghanima-3b45f',
    storageBucket: 'ghanima-3b45f.firebasestorage.app',
    messagingSenderId: '227019778956',
    appId: '1:227019778956:web:d8a874e795a4ccb64e84a9',
  );
}
