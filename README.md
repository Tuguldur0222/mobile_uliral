# Миний Карго

Гадаадаас ирж буй ачааг бүртгэж, явцыг нь хянах Flutter апп. Ачааны дүрэм, бүртгэл, нэвтрэлт, хэрэглэгч ба админы тусдаа нүүр, SQLite схемийг бэлтгэсэн.

## Ажиллуулах

Flutter SDK суулгасан орчинд Android эмулятор эсвэл утсаа холбоод дараах командуудыг ажиллуулна. Төсөл нь энэ орчны Flutter загвараас үүссэн бөгөөд Dart 3.14 болон `material_ui` ашиглана.

1. [Firebase Console](https://console.firebase.google.com/) дээр Android апп бүртгэнэ. Android package name нь `com.example.minii_cargo`. Authentication дотроос Email/Password-ийг идэвхжүүлж, Cloud Firestore сан үүсгэнэ. Android 7.0 буюу API 24 болон түүнээс дээш хувилбар ашиглана.
2. `firebase.example.json`-ийг `firebase.local.json` гэж хуулаад Firebase-ээс авсан Android тохиргоогоор бөглөнө. `google-services.json`-ийн `current_key`, `mobilesdk_app_id`, `project_id`, `project_number` нь харгалзан `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` болно.
3. Cloud Firestore-ийн Rules хэсэгт `firestore.rules`-ийг нийтэлнэ. Клиент өөрийн профайлд зөвхөн `user` эрхээр бүртгүүлнэ. Админы профайлыг төслийн Console дээр үүсгэнэ.

```sh
flutter pub get
flutter run --dart-define-from-file=firebase.local.json
```

Апп утасны дугаараас `<утас>@cargo.invalid` хэлбэрийн дотоод нэвтрэх хаяг үүсгэдэг. Хэрэглэгч дэлгэц дээр утас, нууц үгээ оруулна. Firebase Authentication нууц үгийг хариуцна. SQLite-д баталгаажсан профайлын үндсэн мэдээллийг хадгална. Нэвтрэлтийг сэргээх үед профайл болон эрхийг Firestore серверээс шалгахад интернэт хэрэгтэй.

### Туршилтын админ үүсгэх

Тусдаа туршилтын Firebase төсөлд Authentication хэсгээс `90000001@cargo.invalid` хаягаар хэрэглэгч үүсгэж, туршилтын нууц үгийг тохируулна. Cloud Firestore-ийн `users` collection-д уг бүртгэлийн Auth UID-тай ижил ID бүхий document үүсгээд `name = Туршилтын админ`, `phone = 90000001`, `role = admin` гэсэн string утгуудыг өгнө. Туршилтын APK-г түгээх үед багшид зориулсан demo нууц үгийг энд тэмдэглэнэ.

## Шалгах

```sh
flutter analyze
flutter test
```

## Хавтасны бүтэц

- `lib/` — Аппын Dart код.
- `lib/models/` — Ачааны загвар ба төлөвүүд.
- `lib/data/` — Firebase нэвтрэлт болон SQLite хадгалалт.
- `lib/providers/` — Нэвтрэлтийн төлөв.
- `lib/screens/` — Бүртгүүлэх, нэвтрэх дэлгэц.
- `lib/utils/` — Ачааны дүрэм, оролтын шалгалт.
- `android/` — Android тохиргоо.
- `test/` — Автомат тест.

## Хийгдээгүй хэсэг

Firebase төсөл холбож бодит нэвтрэлт, туршилтын админыг шалгах ажил үлдсэн. Хэрэглэгчийн ачааны бүртгэл, админы ачаа удирдах үйлдэл, ачааны мэдээллийг хоёр санд хадгалах хэсэг дараагийн шатанд орно. Оюутны код ба тариф, дэлгэцийн зураг, Release APK, бичлэгийг тухайн хэсгүүд бэлэн болоход нэмнэ.

## AI ашиглалт

Төлөвлөгөө, Flutter төслийн суурь, ачааны дүрэм, нэвтрэлт, SQLite схем, тестүүдийг бэлтгэхэд Codex ашигласан.
