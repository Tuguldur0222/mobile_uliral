# Миний Карго

Гадаадаас ирж буй ачааг бүртгэж, явцыг нь хянах Flutter апп. Хэрэглэгч өөрийн ачаа, төлөвийн түүх, нийт төлбөрөө харна. Админ бүх ачааг хайж, шүүж, жинлэн төлөвийг нь ахиулна.

[GitHub репозитор](https://github.com/Tuguldur0222/mobile_uliral) · [Firebase төсөл](https://console.firebase.google.com/project/mobile-uliral/overview)

## Туршилтын бүртгэл ба тариф

| Мэдээлэл | Утга |
| --- | --- |
| Оюутны код | `23b1num2350` |
| Тариф | **2500 ₮/кг** |
| Админы туршилтын утас | `90000001` |
| Админы туршилтын нууц үг | `CargoDemo-93Km27` |

Тарифыг `2500 + 100 × оюутны кодын сүүлийн цифр` томьёогоор бодно. Үнийг бүхэл төгрөгт дугуйлж, доод төлбөрийг **3000 ₮** гэж тооцно. Энгийн хэрэглэгч аппын **Шинээр бүртгүүлэх** хэсгээс бүртгэл үүсгэнэ.

## Ажиллуулах

**Бэлэн APK-гаар үзэх.** Тусад нь хавсаргасан ARM64 Release APK-г Android 7.0 буюу API 24 болон түүнээс дээш хувилбартай ARM64 утсанд суулгана. Интернэттэй үед **Миний Карго** аппыг нээнэ.

**Компьютер дээр ажиллуулах.** Android Studio-ийн **Device Manager**-аас Android эмулятор асаагаад төслийн хавтаснаас доорх командуудыг ажиллуулна. Flutter SDK, Dart 3.14 болон Android SDK хэрэгтэй. Энэ төсөл нь Flutter-ийн загвараас үүссэн бөгөөд Material виджетэд `material_ui` ашигладаг.

```powershell
flutter pub get
flutter run --dart-define-from-file=firebase.local.json
```

`firebase.local.json` байгаа бол одоо тохируулсан Firebase төсөлтэй шууд холбогдоно. GitHub-ээс шинээр татсан эх кодод энэ локал файл орохгүй. Тохируулахдаа дараах алхмыг хийнэ.

1. [Firebase Console](https://console.firebase.google.com/) дээр Android апп бүртгэнэ. Android package name нь `com.example.minii_cargo`. Authentication дотроос Email/Password-ийг идэвхжүүлж, Cloud Firestore сан үүсгэнэ. Android 7.0 буюу API 24 болон түүнээс дээш хувилбар ашиглана.
2. `firebase.example.json`-ийг `firebase.local.json` гэж хуулаад Firebase-ээс авсан Android тохиргоогоор бөглөнө. `google-services.json`-ийн `current_key`, `mobilesdk_app_id`, `project_id`, `project_number` нь харгалзан `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` болно.
3. Cloud Firestore-ийн Rules хэсэгт `firestore.rules`-ийг нийтэлнэ. Клиент өөрийн профайлд зөвхөн `user` эрхээр бүртгүүлнэ. Админы профайлыг төслийн Console дээр үүсгэнэ.
4. Жин, үнэ бүртгэхийн тулд Firestore-ийн `settings/tariff` document-д `studentLastDigit` талбарыг бүхэл тоогоор тохируулна. [mobile-uliral Firebase төсөл](https://console.firebase.google.com/project/mobile-uliral/overview) дээр уг утгыг `0` гэж тохируулсан.

Апп утасны дугаараас `<утас>@cargo.invalid` хэлбэрийн дотоод нэвтрэх хаяг үүсгэдэг. Хэрэглэгч дэлгэц дээр утас, нууц үгээ оруулна. Firebase Authentication нууц үгийг хариуцна. SQLite-д баталгаажсан профайлын үндсэн мэдээллийг хадгална. Нэвтрэлтийг сэргээх үед профайл болон эрхийг Firestore серверээс шалгахад интернэт хэрэгтэй.

Шинэ Firebase төсөлд админыг Authentication хэсгээс `90000001@cargo.invalid` хаягаар үүсгэнэ. Firestore-ийн `users` цуглуулгад уг Auth UID-тай ижил ID бүхий баримт үүсгэж `name`, `phone`, `role` гэсэн string талбаруудад `Туршилтын админ`, `90000001`, `admin` утгуудыг өгнө.

## Шалгах

```sh
flutter analyze
flutter test
```

### Firebase туршилт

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

## Release APK

Бодит Firebase тохиргоогоор хөрвүүлнэ. Emulator горим зөвхөн debug build-д идэвхжинэ.

```powershell
flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons --dart-define-from-file=firebase.local.json
```

APK файл `build/app/outputs/flutter-apk/app-release.apk` замд гарна. Энэ файлыг Git репозиторид оруулахгүй бөгөөд хураалгахдаа тусад нь хавсаргана.

Энэ Windows орчинд Firebase тохиргоотой ARM64 Release APK-г `--target-platform android-arm64 --no-tree-shake-icons` сонголтоор амжилттай хөрвүүлсэн. Стандарт build дээр Windows-ийн Application Control x64 snapshot болон font subset хэрэгслийг хориглосон.

## Хавтасны бүтэц

- `lib/` — Аппын Dart код.
- `lib/models/` — Ачааны загвар ба төлөвүүд.
- `lib/data/` — Firebase нэвтрэлт болон SQLite хадгалалт.
- `lib/providers/` — Нэвтрэлтийн төлөв.
- `lib/screens/` — Нэвтрэлт, хэрэглэгчийн ачаа, админы жагсаалт ба удирдлага.
- `lib/router.dart` — Дэлгэц хоорондын шилжилт, эрхийн шалгалт.
- `lib/utils/` — Ачааны дүрэм, оролтын шалгалт.
- `android/` — Android тохиргоо.
- `firestore.rules` — Firebase-д унших, бичих эрхийн дүрэм.
- `test/` — Unit болон widget тест.
- `integration_test/`, `test_driver/`, `tool/` — Firebase эмуляторын бүтэн урсгал ба зураг авах хэрэгсэл.
- `docs/screenshots/` — Аппын таван дэлгэцийн зураг.

## Өгөгдөл хэрхэн хадгалагддаг вэ?

Хэрэглэгчийн ачааг эзэмшигчийн ID-аар шүүж серверээс уншина. Firestore-д ачаа бүртгэх, трак код нөөцлөх болон эхний төлөвийн огноог нэг гүйлгээгээр хадгална. Баталгаажсан жагсаалт, түүхийг SQLite-д нэг гүйлгээгээр хуулна. Өөрчлөлт хийх, жагсаалт шинэчлэхэд интернэт хэрэгтэй.

Админ жинг агуулахад ирсэн төлөвт хадгална. Апп болон Firestore Rules ижил тарифаар үнийг бодож, 3000 ₮-ийн доод үнэ хэрэглэнэ. Төлөв ахихад тухайн төлөвийн огноог сервер дээр нэг гүйлгээгээр хадгална.

## AI ашиглалт

Төслийн дараах ажлуудад OpenAI Codex ашигласан.

- Даалгаврын шаардлагыг задлан төлөвлөх, Flutter төслийн суурь болон хавтасны бүтцийг бэлтгэх.
- Бүртгэл, нэвтрэлт, хэрэглэгч ба админы дэлгэц, ачааны төлөв, жин, үнэ болон оролтын шалгалтын кодыг боловсруулах.
- Firebase Authentication, Firestore Rules, SQLite хадгалалтыг холбох. Төслийн Firebase тохиргоо, туршилтын админ, тарифыг тохируулах.
- README-г засварлах