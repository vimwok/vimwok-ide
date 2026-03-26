# Neovim IDE - Професійне середовище розробки

Сучасна конфігурація Neovim для Python/Django, Go, C/C++ (PlatformIO) та веб-розробки. Табовий workflow, плаваючі вікна, підтримка української клавіатури, 50+ плагінів.

## Основна філософія

- **Табовий workflow** - кожен файл відкривається у власній вкладці, LSP навігація теж
- **Плаваючі вікна** - файловий менеджер, список вкладок, історія проєктів як центровані модальні вікна
- **Мінімум шуму** - діагностика тільки через знаки, без віртуального тексту
- **Ліниве завантаження** - плагіни завантажуються за потребою, теми - при виборі
- **Українська розкладка** - всі клавіші працюють з українською клавіатурою через langmap

## Встановлення

### 1. Системні залежності

```bash
sudo apt update && sudo apt install -y \
  nodejs npm build-essential cmake gettext ninja-build unzip curl git \
  libtool libtool-bin autoconf automake pkg-config \
  clangd golang-go fd-find luarocks cargo composer xclip \
  python3-pip ripgrep codespell \
  libssl-dev libfreetype6-dev libfontconfig1-dev \
  libxcb-shape0-dev libxcb-xfixes0-dev \
  libxkbcommon-dev libxkbcommon-x11-dev libegl1-mesa-dev
```

### 2. Nerd шрифти

```bash
mkdir -p ~/.local/share/fonts && cd /tmp && \
for f in JetBrainsMono FiraCode UbuntuMono Hack CascadiaCode; do
  wget -q "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/${f}.zip"
  unzip -oq "${f}.zip" -d ~/.local/share/fonts/
  rm "${f}.zip"
done && fc-cache -fv
```

Встановіть **UbuntuMono Nerd Font Mono** (або інший Nerd Font) як шрифт терміналу.

### 3. Neovim 0.11+

```bash
# x86_64
curl -LO https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-linux-x86_64.tar.gz
tar xzf nvim-linux-x86_64.tar.gz && sudo mv nvim-linux-x86_64 /opt/nvim

# arm64
curl -LO https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-linux-arm64.tar.gz
tar xzf nvim-linux-arm64.tar.gz && sudo mv nvim-linux-arm64 /opt/nvim

sudo ln -sf /opt/nvim/bin/nvim /usr/bin/nvim
```

### 4. Встановлення конфігурації

```bash
# Бекап існуючої конфігурації
[ -d ~/.config/nvim ] && mv ~/.config/nvim ~/.config/nvim.bak.$(date +%s)
rm -rf ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim

# Клонування та встановлення
git clone --depth 1 https://github.com/orbisgloria/nvim-ide ~/.config/nvim
nvim --headless "+Lazy! sync" "+qa"
nvim  # Перший запуск - плагіни встановляться автоматично
```

### 5. Зовнішні інструменти

Більшість LSP серверів встановлюються автоматично через Mason (`:Mason` для управління).
Деякі інструменти потрібно встановити вручну:

```bash
# Python
pip3 install ruff mypy
# Або у віртуальному середовищі: pip install ruff mypy

# Go (потрібен Go 1.22+)
# Якщо системний Go застарілий, встановіть з backports:
#   sudo apt install -t oldstable-backports golang-go
go install golang.org/x/tools/gopls@latest    # Go LSP
go install mvdan.cc/sh/v3/cmd/shfmt@latest    # Bash форматер

# Node.js інструменти
npm install -g prettier    # JS/TS/Markdown форматер

# Lua
cargo install stylua        # Lua форматер (або: brew install stylua)

# C/C++ (ARM64 - Mason не може встановити, потрібен системний пакет)
sudo apt install clangd
# x86_64: встановлюється автоматично через Mason
```

**Автовстановлення через Mason** (нічого робити не потрібно): pyright, ruff, ts_ls, html, cssls,
emmet_ls, dockerls, yamlls, jsonls, lua_ls, bashls, vue_ls.

---

## Комбінації клавіш

Leader клавіша: `Space` (Пробіл)

### Функціональні клавіші

| Клавіша | Дія |
|---------|-----|
| `F2` | Зберегти та відформатувати |
| `F5` / `F6` | Попередня / Наступна вкладка |
| `F7` | Інспектор коду (символи) |
| `F8` | Список вкладок |
| `F9` | Файловий менеджер |
| `F10` | Список буферів |

### Навігація по вкладках

| Клавіша | Дія |
|---------|-----|
| `Alt+Left/Right` | Попередня / Наступна вкладка |
| `Alt+1..9` | Перейти до вкладки 1-9 |
| `Alt+h/l` | Перемістити вкладку ліворуч/праворуч |
| `Ctrl+t` | Нова вкладка |
| `<leader>tq` | Розумне закриття вкладки |
| `<leader>tc` | Закрити всі збережені вкладки |
| `<leader>tO` | Закрити інші вкладки |
| `ZZ` | Зберегти та закрити |

### LSP навігація

| Клавіша | Дія |
|---------|-----|
| `gd` | Перейти до визначення (нова вкладка) |
| `gD` | Перейти до оголошення (нова вкладка) |
| `gi` | Перейти до реалізації (нова вкладка) |
| `gr` | Показати посилання |
| `K` | Документація під курсором |
| `Ctrl+k` | Підпис функції |
| `<leader>ca` | Дія з кодом |
| `<leader>cn` | Перейменувати символ |
| `<leader>f` | Форматувати буфер |
| `Ctrl+ЛКМ` | Перейти до визначення (миша) |

### Діагностика

| Клавіша | Дія |
|---------|-----|
| `[d` / `]d` | Попередня / Наступна діагностика |
| `gl` | Діагностика рядка |
| `gL` | Діагностика в quickfix |
| `<leader>cC` | Діагностика проєкту (Trouble) |

### Файловий менеджер (`F9` / `<leader>ee`)

| Клавіша | Дія |
|---------|-----|
| `Enter` | Відкрити файл / розгорнути папку |
| `n` | Створити файл/папку |
| `d` | Видалити |
| `r` | Перейменувати |
| `c` / `x` / `p` | Копіювати / Вирізати / Вставити |
| `t` | Згорнути/розгорнути папку (рекурсивно) |
| `T` | Згорнути всі папки |
| `/` або `F` | Фільтр файлів |
| `X` | Очистити фільтр |
| `H` | Показати/сховати приховані файли |
| `C` | Змінити корінь на курсор |
| `P` | Перейти до батьківської папки |
| `Esc` | Закрити |

Підказки клавіш відображаються у футері вікна.

### Історія проєктів (`<leader>eh`)

| Клавіша | Дія |
|---------|-----|
| `/` або `i` | Увійти в режим фільтра |
| `Enter` | Відкрити проєкт |
| `d` | Видалити запис |
| `C` | Очистити всю історію |
| `j/k` | Навігація |
| `q` / `Esc` | Закрити |

Пошук фільтрує проєкти в реальному часі. Навігація працює з режиму фільтра через `Ctrl+j/k` або стрілки.

### Список вкладок (`F8` / `<leader>et`)

| Клавіша | Дія |
|---------|-----|
| `/` або `i` | Увійти в режим фільтра |
| `Enter` | Переключити на вкладку |
| `d` | Закрити вкладку |
| `j/k` | Навігація |
| `q` / `Esc` | Закрити |

### Пошук (Telescope) `<leader>f`

| Клавіша | Дія |
|---------|-----|
| `<leader>ff` | Знайти файли |
| `<leader>fg` | Пошук по тексту (live grep) |
| `<leader>fG` | Пошук по тексту (включно з ігнорованими) |
| `<leader>fb` | Буфери |
| `<leader>fo` | Нещодавні файли |
| `<leader>fd` | Символи документа |
| `<leader>fc` | Знайти та замінити |
| `<leader>fx` | Замінити поточне слово |
| `<leader>fp` | Скопіювати шлях файлу |

### Git `<leader>g`

| Клавіша | Дія |
|---------|-----|
| `]c` / `[c` | Наступний / Попередній hunk |
| `<leader>gs` | Stage hunk |
| `<leader>gr` | Скинути hunk |
| `<leader>gp` | Переглянути hunk |
| `<leader>gb` | Blame рядка |
| `<leader>gt` | Увімкнути/вимкнути blame |
| `<leader>gd` | Diff поточного файлу |

### Форматування `<leader>d`

| Клавіша | Дія |
|---------|-----|
| `<leader>df` | Форматувати документ (автовизначення мови) |
| `<leader>xf` | Увімкнути/вимкнути форматування при збереженні |
| `<leader>ci` | Організувати імпорти (Python/ruff) |
| `<leader>cb` | Форматувати код (Python/ruff) |
| `<leader>cu` | Видалити невикористані імпорти (Python/ruff) |
| `<leader>ds2` / `<leader>ds4` | Встановити 2/4 пробіли |
| `<leader>dst` | Переключити таби/пробіли |
| `<leader>dc0` | Увімкнути/вимкнути colorcolumn |

### Термінал `<leader>xt`

| Клавіша | Дія |
|---------|-----|
| `Ctrl+\` | Перемкнути термінал |
| `<leader>xtf` | Плаваючий термінал |
| `<leader>xth` | Горизонтальний термінал |
| `<leader>xtv` | Вертикальний термінал |
| `<leader>xtp` | Python REPL (з venv) |
| `<leader>xtn` | Node.js REPL |

### Flash навігація

| Клавіша | Дія |
|---------|-----|
| `<leader>fs` | Flash стрибок |
| `<leader>fS` | Flash treesitter |

### Теми `<leader>u`

| Клавіша | Дія |
|---------|-----|
| `<leader>ut` | Вибір теми (з попереднім переглядом) |
| `<leader>us` | Зберегти тему назавжди |
| `<leader>ui` | Інформація про тему |
| `<leader>uI` | Увімкнути/вимкнути напрямні відступів |

### Aerial (Структура коду) `<leader>a`

| Клавіша | Дія |
|---------|-----|
| `<leader>aa` | Показати/сховати структуру |
| `<leader>af` | Знайти символи |

### Copilot `<leader>co`

| Клавіша | Дія |
|---------|-----|
| `<leader>cot` | Увімкнути/вимкнути Copilot |
| `<leader>cos` | Статус Copilot |
| `<leader>cose` | Налаштування (перший раз) |
| `<leader>cosi` | Увійти |
| `<leader>coso` | Вийти |

Коли активний (режим вставки): `Ctrl+J` прийняти, `Ctrl+H` відхилити, `Ctrl+N/P` наступна/попередня підказка.

### Палітра команд

| Клавіша | Дія |
|---------|-----|
| `Space` | Меню лідера |
| `<leader><leader>` | Пошук всіх команд |
| `<leader>?` | Перегляд по групах |

---

## Підтримка мов програмування

### Python
- **LSP:** pyright (типи) + ruff (лінтинг/форматування)
- **Форматер:** ruff через LSP (`<leader>df`)
- **Можливості:** автовизначення venv, організація імпортів, видалення невикористаних імпортів, підтримка Django
- **Налаштування:** 4 пробіли, colorcolumn 79

### Go
- **LSP:** gopls (gofumpt, автоімпорт) - потрібен Go 1.22+ та `go install golang.org/x/tools/gopls@latest`
- **Автоформатування при збереженні:** організація імпортів + форматування
- **Налаштування:** таби (ширина 4), colorcolumn 79

### C/C++ (PlatformIO)
- **LSP:** clangd (системний, з clang-tidy)
- **Форматер:** clangd або clang-format як запасний
- **PlatformIO:** `platformio.ini` розпізнається як корінь проєкту, `.pio/` виключено з пошуку
- **Налаштування:** 4 пробіли, colorcolumn 79

### JavaScript / TypeScript
- **LSP:** ts_ls
- **Форматер:** prettier (`npm i -g prettier`)
- **Налаштування:** 2 пробіли

### Vue.js
- **LSP:** vue_ls (Volar)
- **Налаштування:** 2 пробіли

### Lua
- **LSP:** lua_ls (з підтримкою Neovim API)
- **Форматер:** stylua
- **Налаштування:** 2 пробіли

### HTML / CSS / SCSS
- **LSP:** html + emmet_ls, cssls
- **Налаштування:** HTML 4 пробіли, CSS 2 пробіли

### Django шаблони
- **Подвійний синтаксичний движок:** treesitter + vim regex для підсвітки `<script>`/`<style>`
- **Налаштування:** 4 пробіли, захист від автоформатування

### Bash / Shell
- **LSP:** bashls
- **Форматер:** shfmt (`go install mvdan.cc/sh/v3/cmd/shfmt@latest`)
- **Налаштування:** 2 пробіли

### Markdown
- **LSP:** marksman
- **Форматер:** prettier (`npm i -g prettier`)
- **Рендеринг:** render-markdown плагін (перемикання `<leader>dr`)
- **Налаштування:** динамічне перенесення на 80-120 символів

### Docker / YAML / JSON
- **LSP:** dockerls, yamlls, jsonls (зі schemastore)

---

## Робота з PlatformIO

Конфігурація підтримує PlatformIO з коробки:

1. **clangd** налаштований з `--background-index`, `--clang-tidy`, `--header-insertion=iwyu`
2. **Визначення проєкту** розпізнає `platformio.ini`
3. **Telescope** ігнорує `.pio/` та `.pioenvs/` директорії збірки
4. **Форматування** через clangd LSP або clang-format як запасний варіант

Для найкращих результатів згенеруйте `compile_commands.json`:

```bash
pio run -t compiledb
```

Це дає clangd повні знання про шляхи include та прапорці компілятора.

### Приклад робочого процесу

```bash
# 1. Створити проєкт PlatformIO
pio init --board esp32dev

# 2. Згенерувати compile_commands.json
pio run -t compiledb

# 3. Відкрити у Neovim
nvim .

# 4. F9 - файловий менеджер, відкрити src/main.cpp
# 5. clangd автоматично підключиться з повним автодоповненням
# 6. <leader>df - форматувати C++ код
```

---

## Налаштування Copilot

Copilot **вимкнений за замовчуванням** і завантажується ліниво.

### Перше налаштування

1. Встановіть Node.js 18+ (потрібний для Copilot):
```bash
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs
```

2. У Neovim: `<leader>cose` (Copilot Setup)
3. Відкрийте https://github.com/login/device та введіть показаний код
4. Вмикайте/вимикайте будь-коли через `<leader>cot`

### Використання

| Клавіша | Дія |
|---------|-----|
| `<leader>cot` | Увімкнути/вимкнути |
| `Ctrl+J` | Прийняти підказку (режим вставки) |
| `Ctrl+H` | Відхилити підказку |
| `Ctrl+N/P` | Наступна/Попередня підказка |

---

## Теми оформлення

Доступні теми (переключення через `<leader>ut`):

- **Catppuccin** (Mocha, Latte, Frappe, Macchiato) - за замовчуванням
- **TokyoNight** (Night, Storm, Day, Moon)
- **Gruvbox Material**
- **Kanagawa**
- **Nord**
- **OneDark**

Зберегти назавжди через `<leader>us`. Зберігається у `~/.config/nvim/.last_colorscheme`.

---

## Українська клавіатура

Конфігурація повністю підтримує українську розкладку:

- **Langmap** - всі клавіші Vim (навігація, оператори, команди) працюють в українській розкладці
- **Legendary** - палітра команд (`Space`) показує клавіші відповідно до поточної розкладки
- **Оператори** - `d`, `y`, `c`, `v` та інші базові оператори працюють з українськими літерами

Перемикання розкладки працює на рівні системи (через ibus/fcitx/xkb), Neovim коректно обробляє обидві розкладки.

---

## Структура проєкту

```
~/.config/nvim/
├── init.lua                       # Точка входу, базові налаштування
├── lua/
│   ├── config/                    # Основні модулі
│   │   ├── keymaps.lua            # Базові клавіші
│   │   ├── langmap.lua            # Підтримка української клавіатури
│   │   ├── nvim-tabs.lua          # Розумне управління вкладками
│   │   ├── tabs-list.lua          # Плаваюче вікно списку вкладок
│   │   ├── filetype-settings.lua  # Налаштування по типах файлів
│   │   ├── auto-reload.lua        # Гаряче перезавантаження конфігурації
│   │   ├── python-venv.lua        # Автовизначення venv
│   │   ├── project-detector.lua   # Визначення типу проєкту
│   │   ├── floating-windows.lua   # Утиліти плаваючих вікон
│   │   └── highlights.lua         # Кастомні підсвітки
│   └── plugins/                   # Специфікації плагінів (lazy.nvim)
│       ├── lsp.lua                # Всі LSP сервери
│       ├── mason.lua              # Встановлювач LSP
│       ├── formatting.lua         # Форматери (ruff/stylua/shfmt/prettier/clangd)
│       ├── nvim-tree.lua          # Файловий менеджер + історія проєктів
│       ├── nvim-cmp.lua           # Автодоповнення
│       ├── additional.lua         # Treesitter, Telescope, Git, Термінал
│       ├── legendary.lua          # Палітра команд
│       ├── theme.lua              # Система тем
│       ├── copilot.lua            # GitHub Copilot (лінивий)
│       ├── aerial.lua             # Структура коду
│       ├── trouble.lua            # Список діагностик
│       └── ...
├── ftplugin/                      # Налаштування по мовах
│   ├── python.lua, go.lua, c.lua, cpp.lua, lua.lua
│   ├── javascript.lua, typescript.lua, vue.lua
│   ├── html.lua, htmldjango.lua, css.lua, scss.lua
│   ├── json.lua, yaml.lua, dockerfile.lua, sh.lua
│   └── markdown.lua, rst.lua, ini.lua, toml.lua
└── after/queries/                 # Кастомні treesitter запити
    └── htmldjango/injections.scm  # JS/CSS у Django шаблонах
```

---

## Команди

| Команда | Опис |
|---------|------|
| `:InstallPythonTools` | Встановити ruff + mypy |
| `:PythonToolsStatus` | Перевірити Python інструменти |
| `:CreatePyprojectToml` | Створити шаблон pyproject.toml |
| `:CreatePyrightConfig` | Створити pyrightconfig.json |
| `:ThemeSwitcher` | Вибір теми |
| `:NvimTreeModal` | Файловий менеджер |
| `:NvimTreeRootHistory` | Історія проєктів |
| `:TabsList` | Список вкладок |
| `:CodeInspector` | Браузер символів |
| `:VenvActivate` / `:VenvStatus` | Управління Python venv |
| `:ReloadConfig` | Гаряче перезавантаження конфігурації |

---

## Поради

1. Натисніть `Space` щоб побачити всі доступні групи команд
2. Використовуйте `F7`-`F10` для швидкого доступу до панелей
3. `gd` відкриває визначення у нових вкладках - використовуйте `Alt+Left/Right` для повернення
4. `/` працює як фільтр у файловому менеджері, списку вкладок та історії проєктів
5. `:Mason` для управління LSP серверами
6. Python venv активується автоматично коли відкриваєте проєкт з `.venv/`
7. Всі клавіші працюють з українською розкладкою - не потрібно переключатися на англійську
