# RedSentinel 1.2 — qisqa qo‘llanma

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
