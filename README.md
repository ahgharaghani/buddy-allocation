# Buddy Allocator

[English](#english) · [فارسی](#فارسی)

<a id="english"></a>

## English

You implement a buddy allocator in C. The judge reads commands, calls your
functions, checks every block you hand out, and prints the results.
The full problem statement is in [`statement/problem.md`](statement/problem.md).

### What is in this repository

| File | What it is |
| --- | --- |
| [`statement/problem.md`](statement/problem.md) | The problem statement (Persian). `problem.typ` is its Typst source. |
| [`buddy.h`](buddy.h) | The header shared by your code and the judge. Do not change it. |
| [`judge.zig`](judge.zig) | Source code of the judge. You can read it to see exactly what is checked. |
| [`solution.c`](solution.c) | An empty template. Write your solution here. |
| [`examples/`](examples) | Sample inputs (`.in`) with their expected outputs (`.out`). |

The compiled judge, `judge.o`, is **not** in the repository. Download the one
for your platform from the [Releases](../../releases) page:

| Your system | File to download | Compiler to use |
| --- | --- | --- |
| Linux, x86-64 (also WSL) | `judge-x86_64-linux-gnu.o` | `gcc` |
| Linux, ARM64 | `judge-aarch64-linux-gnu.o` | `gcc` |
| Windows, x86-64 | `judge-x86_64-windows-gnu.o` | `gcc` (MSYS2 UCRT64) or `clang` (MSYS2 CLANG64), not MSVC |
| macOS, Apple Silicon | `judge-aarch64-macos.o` | `clang` (Xcode's `gcc` is also clang) |
| macOS, Intel | `judge-x86_64-macos.o` | `clang` |

Rename the file you downloaded to `judge.o` and put it next to `buddy.h` and
`solution.c`.

### Compile and link

Your code and the judge are compiled separately and then linked into one
program. The judge contains `main`, and it calls the four functions you write
(`buddy_init`, `buddy_shutdown`, `block_alloc`, `block_free`). Your code calls
the two functions the judge provides (`acquire_arena`, `release_arena`).
`buddy.h` declares all six, so both sides agree on them.

```sh
gcc -c solution.c -o solution.o     # 1. compile your code (buddy.h must be in the same folder)
gcc solution.o judge.o -o judge     # 2. link it with the judge
```

On Windows the second command produces `judge.exe`. On macOS use `clang`
in place of `gcc`.

If the link step reports `undefined reference to block_alloc` (or another of
the four functions), your file is missing that function or its signature does
not match `buddy.h`. If it reports a "file format not recognized" error, you
downloaded the `judge.o` for a different platform.

### Run

The judge reads commands from standard input and writes results to standard
output:

```sh
./judge < examples/01.in
```

Compare your output with the expected one:

```sh
./judge < examples/01.in > my.out
diff --strip-trailing-cr my.out examples/01.out    # no output means they match
```

In PowerShell:

```powershell
Get-Content examples\01.in | .\judge.exe > my.out
Compare-Object (Get-Content my.out) (Get-Content examples\01.out)
```

If the judge detects a broken rule (a block outside the arena, overlapping
blocks, a wrong size, a leak at `checkleak`, and so on), it prints a line
starting with `HARD FAIL:` and exits with code 2.

### Commands

| Command | Effect | Output |
| --- | --- | --- |
| `alloc size` | Calls `block_alloc(size, &granted)`. | The block's byte offset from the start of the arena, or `DENIED`. |
| `free id` | Calls `block_free` on block `id`. | `OK` |
| `checkleak` | Only valid once every block is freed. Checks that the arena merged back into one `ARENA_SIZE` block. | `ARENA_OK` |
| `finalreport` | Lists the blocks still allocated. | `BLOCKS n id offset size ...` |

Block ids start at 0 and go up by one on every `alloc`, even when it prints
`DENIED`.

### Building `judge.o` yourself (optional)

If no prebuilt file fits your system, build it from source with
[Zig 0.16](https://ziglang.org/download/):

```sh
zig build-obj judge.zig -I. -lc -O ReleaseSafe -fPIC -fno-stack-check -fstrip -fsingle-threaded -femit-bin=judge.o
```

Add `-target <triple>` (for example `-target x86_64-windows-gnu`) to build for
a different system.

---

<a id="فارسی"></a>

<div dir="rtl">

## فارسی

در این سؤال یک تخصیص‌دهنده‌ی دودویی (Buddy Allocator) را به زبان سی پیاده‌سازی می‌کنید. judge دستورات را می‌خواند، توابع شما را فراخوانی می‌کند، هر بلوکی را که برمی‌گردانید بررسی می‌کند و نتیجه را چاپ می‌کند. صورت کامل سؤال در فایل [`statement/problem.md`](statement/problem.md) آمده است.

### محتوای این مخزن

| فایل | توضیح |
| --- | --- |
| [`statement/problem.md`](statement/problem.md) | صورت سؤال. فایل `problem.typ` نسخه‌ی Typst همین صورت سؤال است. |
| [`buddy.h`](buddy.h) | هدری که بین کد شما و judge مشترک است. آن را تغییر ندهید. |
| [`judge.zig`](judge.zig) | کد منبع judge. با خواندن آن می‌توانید ببینید دقیقاً چه چیزهایی بررسی می‌شود. |
| [`solution.c`](solution.c) | یک قالب خالی. راه‌حل خود را در این فایل بنویسید. |
| [`examples/`](examples) | چند ورودی نمونه (`.in`) به‌همراه خروجی مورد انتظار (`.out`). |

فایل کامپایل‌شده‌ی judge یعنی `judge.o` داخل مخزن **نیست**. نسخه‌ی مخصوص سیستم خود را از صفحه‌ی [Releases](../../releases) دریافت کنید:

| سیستم شما | فایلی که باید دریافت کنید | کامپایلر |
| --- | --- | --- |
| لینوکس x86-64 (و WSL) | `judge-x86_64-linux-gnu.o` | `gcc` |
| لینوکس ARM64 | `judge-aarch64-linux-gnu.o` | `gcc` |
| ویندوز x86-64 | `judge-x86_64-windows-gnu.o` | `gcc` (محیط UCRT64 در MSYS2) یا `clang` (محیط CLANG64 در MSYS2)، نه MSVC |
| مک با تراشه‌ی Apple Silicon | `judge-aarch64-macos.o` | `clang` (دستور `gcc` در Xcode هم همان clang است) |
| مک با پردازنده‌ی Intel | `judge-x86_64-macos.o` | `clang` |

نام فایل دریافت‌شده را به `judge.o` تغییر دهید و آن را کنار `buddy.h` و `solution.c` قرار دهید.

### کامپایل و لینک کردن

کد شما و judge جداگانه کامپایل می‌شوند و سپس در یک برنامه‌ی واحد به هم لینک می‌شوند. تابع `main` داخل judge است و چهار تابعی را که شما می‌نویسید (`buddy_init`، `buddy_shutdown`، `block_alloc` و `block_free`) فراخوانی می‌کند. کد شما هم دو تابعی را که judge در اختیارتان می‌گذارد (`acquire_arena` و `release_arena`) فراخوانی می‌کند. هر شش تابع در `buddy.h` تعریف شده‌اند تا هر دو طرف امضای یکسانی از آن‌ها ببینند.

</div>

```sh
gcc -c solution.c -o solution.o     # 1. compile your code (buddy.h must be in the same folder)
gcc solution.o judge.o -o judge     # 2. link it with the judge
```

<div dir="rtl">

در ویندوز، دستور دوم فایل `judge.exe` را می‌سازد. در مک به‌جای `gcc` از `clang` استفاده کنید.

اگر مرحله‌ی لینک خطای `undefined reference to block_alloc` (یا یکی دیگر از آن چهار تابع) داد، یعنی آن تابع در کد شما وجود ندارد یا امضای آن با `buddy.h` یکی نیست. اگر خطایی مانند «file format not recognized» دیدید، فایل `judge.o` مربوط به سیستم دیگری را دریافت کرده‌اید.

### اجرا

judge دستورات را از ورودی استاندارد می‌خواند و نتیجه را در خروجی استاندارد چاپ می‌کند:

</div>

```sh
./judge < examples/01.in
```

<div dir="rtl">

برای مقایسه‌ی خروجی خود با خروجی مورد انتظار:

</div>

```sh
./judge < examples/01.in > my.out
diff --strip-trailing-cr my.out examples/01.out    # no output means they match
```

<div dir="rtl">

در PowerShell:

</div>

```powershell
Get-Content examples\01.in | .\judge.exe > my.out
Compare-Object (Get-Content my.out) (Get-Content examples\01.out)
```

<div dir="rtl">

اگر judge نقض یکی از قوانین را تشخیص دهد (بلوکی خارج از ناحیه‌ی حافظه، هم‌پوشانی بلوک‌ها، اندازه‌ی نادرست، نشت حافظه در `checkleak` و مانند آن)، خطی را که با `HARD FAIL:` شروع می‌شود چاپ می‌کند و با کد ۲ خارج می‌شود.

### دستورات

| دستور | کاری که انجام می‌دهد | خروجی |
| --- | --- | --- |
| `alloc size` | تابع `block_alloc(size, &granted)` را فراخوانی می‌کند. | آفست بایت شروع بلوک نسبت به ابتدای ناحیه‌ی حافظه، یا `DENIED` |
| `free id` | تابع `block_free` را برای بلوک با شناسه‌ی `id` فراخوانی می‌کند. | `OK` |
| `checkleak` | فقط وقتی معتبر است که همه‌ی بلوک‌ها آزاد شده باشند. بررسی می‌کند که ناحیه‌ی حافظه دوباره به یک بلوک یکپارچه به اندازه‌ی `ARENA_SIZE` تبدیل شده باشد. | `ARENA_OK` |
| `finalreport` | بلوک‌هایی را که هنوز تخصیص‌یافته‌اند فهرست می‌کند. | `BLOCKS n id offset size ...` |

شناسه‌ی بلوک‌ها از صفر شروع می‌شود و با هر `alloc` یکی زیاد می‌شود، حتی اگر خروجی آن `DENIED` باشد.

### ساختن `judge.o` به‌دست خودتان (اختیاری)

اگر هیچ‌کدام از فایل‌های آماده با سیستم شما سازگار نبود، می‌توانید آن را با [Zig 0.16](https://ziglang.org/download/) از روی کد منبع بسازید:

</div>

```sh
zig build-obj judge.zig -I. -lc -O ReleaseSafe -fPIC -fno-stack-check -fstrip -fsingle-threaded -femit-bin=judge.o
```

<div dir="rtl">

برای ساختن نسخه‌ی مخصوص یک سیستم دیگر، گزینه‌ی `-target <triple>` را اضافه کنید (مثلاً `-target x86_64-windows-gnu`).

</div>
