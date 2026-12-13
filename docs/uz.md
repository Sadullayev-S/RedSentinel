# RedSentinel 1.3 — qisqa qo‘llanma

Linux tizimida loyiha papkasidan ishga tushiring. Faqat o‘zingizga tegishli yoki tekshirishga ruxsat berilgan papkalarni tanlang. Administrator huquqi kerak emas.

```bash
./redsentinel.sh doctor
./redsentinel.sh scope --file examples/scope.txt --output results
./redsentinel.sh audit --path examples --redact --output results
./redsentinel.sh report --input results
```

Umumiy hisobotni `results/summary.md` faylidan o‘qing. `results/local-audit.json` faylida tekshirilgan fayllar va topilmalar soni bor. Bitta fayl bir nechta topilmaga sabab bo‘lishi mumkin.

- `--redact` audit hisobotidagi fayl nomlarini raqam bilan almashtiradi. `scope-validated.txt` manzillarni saqlaydi. Hisobotni ulashishdan oldin tekshiring.
- `--fail-on-findings` topilma bo‘lsa hisobotni saqlaydi va 1 kodini qaytaradi.
- `scope` har bir satrda bitta domen, IPv4 yoki IPv4/CIDR qabul qiladi. 1 kodi chiqsa xato satrlarni tuzating. Bo‘sh ro‘yxat ham rad etiladi.

## Fayllar o‘zgarganini tekshirish

```bash
./redsentinel.sh integrity examples results/baseline.sha256
./redsentinel.sh verify examples results/baseline.sha256
```

Birinchi buyruqni bir marta bajaring. Keyin ikkinchi buyruq bilan solishtiring. 0 moslikni, 1 farqni bildiradi. Farq chiqsa asl ro‘yxatni saqlang va sababini tekshiring. Ro‘yxat imzolanmagan, uni ishonchli joyda saqlang. Tekshiruv fayl huquqlari, bo‘sh papkalar va ramziy havolalarni qamrab olmaydi.

## 1.3 — auditlarni solishtirish

Python 3.9 yoki yangirog‘i kerak. Natijalarni ikki alohida papkaga saqlang.

```bash
./redsentinel.sh audit --path examples --output old --redact
# Kerakli o‘zgarishlardan keyin yana tekshiring
./redsentinel.sh audit --path examples --output new --redact
./redsentinel.sh compare old/local-audit.json new/local-audit.json --fail-on-increase
./redsentinel.sh dashboard new/local-audit.json --before old/local-audit.json --lang uz --output new/audit.html
```

HTML faylni brauzerda internetsiz ochish mumkin. Taqqoslash faqat sonlarga asoslanadi. Bir toifada yangi fayl qo‘shilib, boshqasi o‘chirilsa farq ko‘rinmasligi mumkin.

## Hisobotni kalit bilan himoyalash

```bash
mkdir -p -m 700 "$HOME/.redsentinel"
key="$HOME/.redsentinel/team.key"
./redsentinel.sh keygen "$key"
./redsentinel.sh seal new/audit.html "$key" new/audit.hmac
./redsentinel.sh verify-seal new/audit.html "$key" new/audit.hmac
```

Kalitni bir marta yarating va alohida saqlang. Uni GitHub’ga yuklamang. HMAC faylni shifrlamaydi. Kalit egasi yangi tasdiqlash kodini ham yarata oladi.
