# Keyboard Layout Fix

macOS menyu satridagi **⇧⇧** belgisi orqali boshqariladigan klaviatura tuzatgichi.

- Yozayotgan joyingizda Shift’ni tezda ikki marta bosib qo‘yib yuboring. Belgilangan matn yoki joriy satrning kursor oldidagi qismi tuzatiladi. Masalan, `Ghbdtn` → `Привет`.
- Ikki faol klaviatura joylashuvi bo‘lsa, ilova ikkinchisini avtomatik tanlaydi. Uch yoki undan ko‘p bo‘lsa, almashtirmoqchi bo‘lgan joylashuvlardan birini faollashtiring va **⇧⇧** menyusida ikkinchisini **Juftlash** orqali tanlang. Juftlik ilova yopilguncha amal qiladi.
- Muvaffaqiyatli tuzatishdan keyin ilova macOS klaviatura joylashuvini ham almashtiradi.
- Koreyscha **2-Set** faol bo‘lsa, Hangul belgilariga mos lotin tugmalari tiklanadi. Masalan, `ㅗ디ㅣㅐ` → `hello`. Ilova davomida yozish uchun ABC yoki U.S. joylashuviga o‘tadi.
- Ilovaga macOS’ning **Accessibility** va **Input Monitoring** ruxsatlari kerak. macOS 27.3’da **System & App Protection Override → Choose Apps** orqali faqat tuzatish ishlatiladigan ilovani tanlash mumkin. **⇧⇧** menyusidan ruxsat so‘rash, holatni ko‘rish, ilovani vaqtincha to‘xtatish yoki yopish mumkin.

Ilova matnni vaqtincha xotirada o‘giradi. U matnni faylga yozmaydi, almashish buferiga qo‘ymaydi va tarmoqqa yubormaydi. Parol maydonlari va macOS’ning Secure Input rejimi chetlab o‘tiladi. Klaviatura hodisalari faqat ikki marta Shift bosilganini aniqlash uchun ishlatiladi.

Tuzatish macOS Accessibility orqali matn oralig‘ini o‘qish va tahrirlash imkonini beradigan maydonlarda ishlaydi. Bir urinishda 2 048 tagacha UTF-16 birligi qayta ishlanadi. Ilova oddiy va Shift bilan bosiladigan tugmalarni hamda koreyscha 2-Set kiritilgan matnni qo‘llaydi.

Mavjud Xcode vositalari bilan qayta yig‘ish uchun loyiha papkasida `./build.sh` buyrug‘ini bajaring. Tayyor ilova `build/Keyboard Layout Fix.app` ichida.
