# NEON//CORE — Android Edition

بازی اکشن/بقای سه‌بعدی با نقشهٔ رویه‌ای، شیدر پلاسمای GLSL و هندسهٔ تولیدشده با کد. هیچ Sprite، مدل سه‌بعدی، تکسچر یا انیمیشن آماده‌ای در پروژه استفاده نمی‌شود.

## موتور و هدف
- Godot 4.7.2 Stable، GDScript
- Renderer: Mobile (Vulkan)
- جهت نمایش: عمودی (Portrait)، نسبت پایهٔ 9:20
- بستهٔ اندروید: \`com.neoncore.arena\`
- ABI خروجی CI: ARM64 و x86_64 (برای نصب روی دستگاه و تست شبیه‌ساز)
- صدا: موج‌های صوتی رویه‌ای ساخته‌شده با AudioStreamWAV در زمان اجرا

## گیم‌پلی
- ۹ اتاق متصل در مسیر مارپیچی، در سه زیست‌بوم: Neon Catacombs، Reactor Foundry، Void Observatory
- ۱۵ موج، باس در موج‌های ۵، ۱۰ و ۱۵
- هشت آرکتایپ دشمن: Wisp Runner، Bastion Brute، Siphon Leech، Arc Sentry، Prism Splitter، Phase Stalker، Rift Sapper، Choir Oracle
- شش هستهٔ قابل جمع‌آوری: Azure، Crimson، Violet، Prism Aegis، Flux Step و Chrono Field
- دشمن‌ها هستهٔ انرژی دراپ می‌کنند؛ با دکمهٔ PICK برداشته می‌شود و در شش اسلات Inventory ذخیره می‌شود.
- پس از هر موج، انرژی و سلامت کمی بازیابی می‌شوند؛ ارتقای تدریجی پس از موج‌های زوج اعمال می‌شود.
- رکورد امتیاز و بالاترین موج در \`user://neon_core_progress.cfg\` ذخیره می‌شوند.

## کنترل
### Android
- جوی‌استیک مجازی پایین چپ: حرکت
- FIRE پایین راست: شلیک خودکار به نزدیک‌ترین هدف
- DASH: حرکت انفجاری و پنجرهٔ کوتاه آسیب‌ناپذیری
- POWER: مصرف قدرت انتخاب‌شده
- PICK: برداشتن هستهٔ نزدیک
- شش اسلات بالای HUD: انتخاب نوع قدرت
- II: مکث/ادامه
- SND: روشن/خاموش‌کردن موسیقی

ورودی چندلمسی پشتیبانی می‌شود؛ می‌توان هم‌زمان حرکت، شلیک و Dash داشت. انتخاب موسیقی ذخیره می‌شود و پس از پایان بازی با لمس صفحه می‌توان اجرای تازه‌ای شروع کرد.

هندسه‌ها، مدارها، ذرات، متریال‌ها و افکت‌های داخل بازی procedural هستند؛ فایل SVG فقط آیکون لانچر Android است.

### Desktop برای توسعه
- WASD یا کلیدهای جهت: حرکت
- کلیک چپ یا F: شلیک
- Space یا Shift: Dash
- Q: استفاده از قدرت
- 1 تا 6: انتخاب اسلات
- Esc: مکث
- M: روشن/خاموش‌کردن موسیقی

## اجرای پروژه در Godot
1. Godot 4.7.2 را نصب کنید.
2. از Godot Project Manager، پوشهٔ \`neon-core\` را Import کنید.
3. صحنهٔ اصلی \`scenes/main.tscn\` است.
4. Renderer پروژه روی Mobile تنظیم شده است.

## تست خودکار
از ریشهٔ مخزن:
\`\`\`bash
godot --headless --editor --path neon-core --import
godot --headless --path neon-core --script res://tests/smoke_test.gd
godot --headless --path neon-core --script res://tests/gameplay_test.gd
\`\`\`

## ساخت APK
تنظیمات export در \`export_presets.cfg\` قرار دارد. روی سیستم محلی باید JDK 17، Android SDK، و Export Templates هم‌نسخهٔ Godot نصب باشند. اجرای GitHub Actions روی شاخهٔ \`neon-core-expansion\` تست‌ها و خروجی APK را در Artifact با نام \`NEON-CORE-Android-debug\` قرار می‌دهد.

APK ساخته‌شده از این Workflow، نسخهٔ Debug است و برای انتشار فروشگاهی امضای Release جداگانه لازم دارد.

## ساختار
- \`scripts/arena_builder.gd\`: ساخت ۹ اتاق، مدارها، سازه‌ها و راهروها
- \`scripts/plasma_factory.gd\`: ساخت مواد و هندسهٔ رویه‌ای
- \`scripts/player_core.gd\`: بازیکن و مدارهای مداری
- \`scripts/enemy_core.gd\`: هشت نوع دشمن و باس‌های چندفازی
- \`scripts/main.gd\`: موج‌ها، برخورد، دراپ‌ها، Inventory و قدرت‌ها
- \`scripts/touch_hud.gd\`: HUD و ورودی چندلمسی
- \`scripts/audio_director.gd\`: موسیقی و افکت‌های صوتی رویه‌ای
- \`shaders/\`: شیدر پلاسمای سه‌بعدی، مدارها و کف
- \`tests/\`: تست Smoke و Gameplay

## محدودیت‌های شفاف
تست GitHub Actions، ساخت، نصب و اجرای شبیه‌ساز را بررسی می‌کند. این معادل تست روی GPU واقعی گوشی فیزیکی نیست؛ FPS و کیفیت نهایی دستگاه باید جداگانه روی گوشی هدف سنجیده شود.
