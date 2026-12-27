# Миний Карго

Гадаадаас ирж буй ачааг бүртгэж, явцыг нь хянах Flutter апп. Хэрэглэгч өөрийн ачаа, төлөвийн түүх, нийт төлбөрөө харна. Админ бүх ачааг хайж, шүүж, жинлэн төлөвийг нь ахиулна.

## Ажиллуулах

Flutter SDK суулгасан орчинд Android эмулятор эсвэл утсаа холбоод дараах командуудыг ажиллуулна. Төсөл нь энэ орчны Flutter загвараас үүссэн бөгөөд Dart 3.14 болон `material_ui` ашиглана.

1. [Firebase Console](https://console.firebase.google.com/) дээр Android апп бүртгэнэ. Android package name нь `com.example.minii_cargo`. Authentication дотроос Email/Password-ийг идэвхжүүлж, Cloud Firestore сан үүсгэнэ. Android 7.0 буюу API 24 болон түүнээс дээш хувилбар ашиглана.
2. `firebase.example.json`-ийг `firebase.local.json` гэж хуулаад Firebase-ээс авсан Android тохиргоогоор бөглөнө. `google-services.json`-ийн `current_key`, `mobilesdk_app_id`, `project_id`, `project_number` нь харгалзан `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` болно.
3. Cloud Firestore-ийн Rules хэсэгт `firestore.rules`-ийг нийтэлнэ. Клиент өөрийн профайлд зөвхөн `user` эрхээр бүртгүүлнэ. Админы профайлыг төслийн Console дээр үүсгэнэ.
4. Жин, үнэ бүртгэхийн тулд Firestore-ийн `settings/tariff` document-д `studentLastDigit` талбарыг бүхэл тоогоор тохируулна. [mobile-uliral Firebase төсөл](https://console.firebase.google.com/project/mobile-uliral/overview) дээр уг утгыг `0` гэж тохируулсан.

```sh
flutter pub get
flutter run --dart-define-from-file=firebase.local.json
```

Апп утасны дугаараас `<утас>@cargo.invalid` хэлбэрийн дотоод нэвтрэх хаяг үүсгэдэг. Хэрэглэгч дэлгэц дээр утас, нууц үгээ оруулна. Firebase Authentication нууц үгийг хариуцна. SQLite-д баталгаажсан профайлын үндсэн мэдээллийг хадгална. Нэвтрэлтийг сэргээх үед профайл болон эрхийг Firestore серверээс шалгахад интернэт хэрэгтэй.

### Оюутны код, тариф, туршилтын админ

- Оюутны код `23b1num2350`. Сүүлийн цифр 0 тул тариф **2500 ₮/кг**.
- Firebase-тэй APK дээр админ нэвтрэх утас `90000001`. Туршилтын нууц үгийг тусад нь авна.

Админыг Firebase Authentication-д `90000001@cargo.invalid` хаягаар бүртгэсэн. Firestore-ийн `users` collection-д уг Auth UID-тай ижил ID бүхий document-д `name = Туршилтын админ`, `phone = 90000001`, `role = admin` гэсэн string утгуудыг хадгалсан.

## Шалгах

```sh
flutter analyze
flutter test
```

### Орон нутгийн Firebase туршилт

Туршилт `demo-minii-cargo` нэртэй Firebase Emulator төсөл дээр ажиллана. Android эмулятор, Java болон Firebase CLI хэрэгтэй. Firebase Emulator-оо нэг терминалд асаана.

```powershell
firebase emulators:start --project demo-minii-cargo --only auth,firestore
```

Хоёр дахь терминалд тестийн админ болон тарифыг үүсгээд, Android эмулятор асаалттай үед бүрэн урсгалын тестийг ажиллуулна. `-d` параметрт `flutter devices`-ээр гарсан эмуляторын ID-г хэрэглэнэ.

```powershell
powershell -ExecutionPolicy Bypass -File tool/emulator_seed.ps1
flutter drive -d emulator-5554 --driver=test_driver/cargo_driver.dart --target=integration_test/cargo_flow_test.dart --dart-define=CARGO_FIREBASE_EMULATOR=true --dart-define=CARGO_CAPTURE_SCREENSHOTS=true
```

Энэ локал туршилтын админ `90000001` утас, `CargoDemo2026` нууц үгтэй. Анхдагч туршилтын тариф 2500 ₮/кг. Бодит төсөлд оюутны кодын сүүлийн цифрийг тусад нь тохируулна. Амжилттай авсан дэлгэцийн зургууд `docs/screenshots/` хавтаст хадгалагдана.

Шалгалтаар 11 unit тест, 6 widget тест болон Android эмулятор дээрх Firebase бүрэн урсгалын 1 тест давсан. Бүрэн урсгалд ачаа нэмэх, жин хадгалахаас өмнө төлөв ахихгүй байх, жин хадгалах, олгох, хэрэглэгч төлөвийн түүхээ харахыг шалгасан. Энгийн хэрэглэгч бүх ачааны жагсаалт болон тарифын тохиргоог Firestore-оос уншихад эрх хүрэхгүйг мөн шалгасан.

## Дэлгэцийн зургууд

Зургуудыг Android эмулятор дээр Firebase Emulator болон туршилтын өгөгдлөөр ажиллуулж авсан. Үнийн жишээнд 2500 ₮/кг тариф ашигласан.

| Нэвтрэх | Миний ачаа | Админы жагсаалт |
| --- | --- | --- |
| <img src="docs/screenshots/01-login.png" width="180" alt="Нэвтрэх дэлгэц"> | <img src="docs/screenshots/02-my-cargos.png" width="180" alt="Хэрэглэгчийн ачааны жагсаалт"> | <img src="docs/screenshots/03-admin-list.png" width="180" alt="Админы ачааны жагсаалт"> |

| Жин ба үнэ | Олгосон ачааны түүх |
| --- | --- |
| <img src="docs/screenshots/04-weight-price.png" width="180" alt="2.5 кг ачааны үнэ"> | <img src="docs/screenshots/05-issued-history.png" width="180" alt="Олгосон төлөв болон өмнөх төлөвийн огноо"> |

### Release APK

Бодит Firebase тохиргоогоор хөрвүүлнэ. Emulator горим зөвхөн debug build-д идэвхжинэ.

```powershell
flutter build apk --release --dart-define-from-file=firebase.local.json
```

APK файл `build/app/outputs/flutter-apk/app-release.apk` замд гарна. [Бичлэг, хамгаалалтын төлөвлөгөө](docs/demo-outline.md)-нд үзүүлэх дараалал болон тайлбарлах файлуудыг оруулсан.

Энэ Windows орчинд Firebase тохиргоотой ARM64 Release APK-г `--target-platform android-arm64 --no-tree-shake-icons` сонголтоор амжилттай хөрвүүлсэн. Стандарт build дээр Windows-ийн Application Control x64 snapshot болон font subset хэрэгслийг хориглосон.

## Хавтасны бүтэц

- `lib/` — Аппын Dart код.
- `lib/models/` — Ачааны загвар ба төлөвүүд.
- `lib/data/` — Firebase нэвтрэлт болон SQLite хадгалалт.
- `lib/providers/` — Нэвтрэлтийн төлөв.
- `lib/screens/` — Бүртгүүлэх, нэвтрэх дэлгэц.
- `lib/screens/admin_screen.dart` — Админы жагсаалт, хайлт, шүүлт, жин ба төлөв.
- `lib/utils/` — Ачааны дүрэм, оролтын шалгалт.
- `android/` — Android тохиргоо.
- `test/` — Автомат тест.

## Хийгдээгүй хэсэг

Бодит Firebase-тэй ARM64 Release APK-г Android эмуляторт суулгаж, туршилтын админаар нэвтрэн ачааны жагсаалт ачаалсныг шалгасан. Firestore-оос админы профайл, тарифыг мөн баталгаажуулсан. Ачаа бүртгэлээс олголт хүртэлх бүтэн урсгалыг Firebase эмуляторын өгөгдлөөр шалгасан. Бодит Firebase дээр бүтэн урсгалыг дахин турших болон 10–15 минутын дэлгэцийн бичлэг хийх ажил үлдсэн.

Хэрэглэгчийн ачааг эзэмшигчийн ID-аар шүүж серверээс уншина. Firestore-д ачаа бүртгэх, трак код нөөцлөх болон эхний төлөвийн огноог нэг гүйлгээгээр хадгална. Баталгаажсан жагсаалт, түүхийг SQLite-д нэг гүйлгээгээр хуулна. Өөрчлөлт хийх, жагсаалт шинэчлэхэд интернэт хэрэгтэй.

Админ жинг агуулахад ирсэн төлөвт хадгална. Апп болон Firestore Rules ижил тарифаар үнийг бодож, 3000 ₮-ийн доод үнэ хэрэглэнэ. Төлөв ахихад тухайн төлөвийн огноог сервер дээр нэг гүйлгээгээр хадгална.

## AI ашиглалт

Төлөвлөгөө, Flutter төслийн суурь, ачааны дүрэм, нэвтрэлт, хэрэглэгч ба админы дэлгэц, хадгалалт, тестүүд болон бичлэгийн төлөвлөгөөг бэлтгэхэд Codex ашигласан.
