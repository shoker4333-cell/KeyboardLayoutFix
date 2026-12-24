# Keyboard Layout Fix

macOS menyu satridagi **⇧⇧** belgisi orqali boshqariladigan klaviatura tuzatgichi.

## Yuklab olish va sozlash

Tayyor ZIP Apple silicon (M-seriyali) Mac va macOS 13 yoki yangiroq versiya uchun.

1. [ZIP’ni GitHub Releases’dan yuklab oling](https://github.com/shoker4333-cell/KeyboardLayoutFix/releases/download/v1.0.0/KeyboardLayoutFix-v1.0.0-macOS-arm64.zip). Finder’da ZIP’ni ikki marta bosing, **Keyboard Layout Fix.app** faylini **Applications** papkasiga ko‘chiring va oching.
2. Bu nusxa Apple notarizatsiyasidan o‘tmagan. macOS ochishni bloklasa va faylni shu relizdan yuklaganingizga ishonchingiz komil bo‘lsa, **System Settings → Privacy & Security → Open Anyway** orqali tasdiqlang. [Apple qo‘llanmasi](https://support.apple.com/en-us/102445)
3. **System Settings → Privacy & Security → Input Monitoring** bo‘limida **Keyboard Layout Fix**’ni yoqing. Ro‘yxatda bo‘lmasa, **+** orqali **Applications** papkasidan ilovani qo‘shing. **Quit & Reopen** chiqsa, shuni tanlang. [Apple qo‘llanmasi](https://support.apple.com/en-asia/guide/mac-help/mchl4cedafb6/27/mac/27)
4. **Privacy & Security → Accessibility** bo‘limida **Keyboard Layout Fix**’ga ruxsat bering. macOS 27.3’da **System & App Protection Override → Choose Apps** orqali ilovani qo‘shing va matn tuzatiladigan ilovalarni, masalan **TextEdit**’ni tanlang. **Ask First** rejimida macOS so‘raganda ruxsatni tasdiqlang. [Apple qo‘llanmasi](https://support.apple.com/en-us/149699)

TextEdit’da ruscha klaviaturada `руддщ` yozing va Shift’ni ikki marta bosing. Matn `hello`ga o‘zgarishi kerak.

## Ishlatish

- Yozayotgan joyingizda Shift’ni tezda ikki marta bosib qo‘yib yuboring. Belgilangan matn yoki joriy satrning kursor oldidagi qismi tuzatiladi. Masalan, `Ghbdtn` → `Привет`.
- Ikki faol klaviatura joylashuvi bo‘lsa, ilova ikkinchisini avtomatik tanlaydi. Uch yoki undan ko‘p bo‘lsa, almashtirmoqchi bo‘lgan joylashuvlardan birini faollashtiring va **⇧⇧** menyusida ikkinchisini **Juftlash** orqali tanlang. Juftlik ilova yopilguncha amal qiladi.
- Muvaffaqiyatli tuzatishdan keyin ilova macOS klaviatura joylashuvini ham almashtiradi.
- Koreyscha **2-Set** faol bo‘lsa, Hangul belgilariga mos lotin tugmalari tiklanadi. Masalan, `ㅗ디ㅣㅐ` → `hello`. Ilova davomida yozish uchun ABC yoki U.S. joylashuviga o‘tadi.
- **⇧⇧** menyusidan ruxsat so‘rash, holatni ko‘rish, ilovani vaqtincha to‘xtatish yoki yopish mumkin.

Ilova matnni vaqtincha xotirada o‘giradi. U matnni faylga yozmaydi, almashish buferiga qo‘ymaydi va tarmoqqa yubormaydi. Parol maydonlari va macOS’ning Secure Input rejimi chetlab o‘tiladi. Klaviatura hodisalari faqat ikki marta Shift bosilganini aniqlash uchun ishlatiladi.

Tuzatish macOS Accessibility orqali matn oralig‘ini o‘qish va tahrirlash imkonini beradigan maydonlarda ishlaydi. Bir urinishda 2 048 tagacha UTF-16 birligi qayta ishlanadi. Ilova oddiy va Shift bilan bosiladigan tugmalarni hamda koreyscha 2-Set kiritilgan matnni qo‘llaydi.

Mavjud Xcode vositalari bilan qayta yig‘ish uchun loyiha papkasida `./build.sh` buyrug‘ini bajaring. Tayyor ilova `build/Keyboard Layout Fix.app` ichida.
