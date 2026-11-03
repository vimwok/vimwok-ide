# Підготовка Neovim IDE на Debian

[English](SETUP_DEBIAN.md) · [Конфігурація редактора та клавіші](README.UK.md)

Ця інструкція описує підготовку Debian 13 (trixie) до роботи з Neovim IDE:
Neovim, шрифти, конфігурацію, мовні інструменти й необов'язковий пункт меню
для запуску в окремому вікні термінала. Команди розраховані на Bash і стандартні
XDG-шляхи. Якщо задано `XDG_CONFIG_HOME` чи інші XDG-змінні, використовуй свої шляхи.
Блоки `sh` виконуй у терміналі, а команди блоків `vim` — всередині Neovim після `:`.


Обери потрібний маршрут: розділи 1–5 готують консольний редактор і мовні
можливості; розділ 6 додає окреме вікно IDE, пункт меню та скорочення Cinnamon;
розділи 7–9 — буфер обміну, tmux і перевірку. Встановлюй інструменти лише для
потрібних мов. Робоче встановлення складається з трьох окремих шарів:

| Шар | Чим встановлюється | Що забезпечує |
| --- | --- | --- |
| Плагіни редактора | lazy.nvim при першому запуску; `:Lazy restore` | Дерево файлів, меню доповнення, вибір тем та інші можливості редактора |
| Парсери синтаксису | `:ParsersInstall` / `:TSInstall мова` | Підсвічування Tree-sitter |
| Середовища, мовні сервери й форматери | Пакунки ОС, Mason або залежності проєкту | Аналіз, доповнення й форматування для вибраних мов |

На сервері або через SSH достатньо консольного запуску; шрифт встановлюється
на комп'ютері, який показує термінал. Для Alacritty й меню потрібна графічна сесія.
У Debian 12 старіші пакети, зокрема Alacritty з YAML-конфігурацією; перед відповідним
розділом встанови версію Alacritty з підтримкою TOML (0.13+).

Для автоматичного вибору компонентів і встановлення запусти `bash setup.bash`
зі склонованого репозиторію. `bash setup.bash --check` перевіряє систему,
а `--dry-run --install editor,config,plugins,font` показує план без змін.
Скрипт використовує перевірені архіви з цієї інструкції, зберігає резервну
копію конфігурації та встановлює мовні інструменти лише для вибраних груп.

## 1. Встанови базові інструменти

Пакети встановлюються через sudo; решта налаштувань належить звичайному користувачу.
Git завантажує плагіни, curl/unzip — архіви, build-essential надає компілятор і make
для парсерів та нативного сортувальника, fontconfig реєструє шрифти.
Ripgrep забезпечує пошук файлів і тексту.

```sh
sudo apt update
sudo apt install --no-install-recommends \
  git curl ca-certificates unzip xz-utils build-essential fontconfig ripgrep
```

Підготуй каталог виконуваних файлів користувача:

```sh
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
```

Один раз додай наведений рядок до `~/.profile`, якщо його ще немає. Якщо оболонка
пізніше перевизначає PATH, вона також має залишати цей каталог у списку.

```sh
export PATH="$HOME/.local/bin:$PATH"
```

Після завершення встановлення вийди з графічної сесії та увійди знову, щоб програми
з меню отримали той самий PATH. Команда export вище змінює лише поточну оболонку;
відкриття ще одного термінала не замінює повторного входу до графічної сесії.

## 2. Встанови сумісний Neovim

Конфігурація потребує **Neovim 0.11.3+**, перевірена версія — **0.11.5**.
Спочатку виконай `nvim --version`; якщо сумісна версія вже є, цей крок пропусти.
[Стандартний пакет Debian 13](https://packages.debian.org/trixie/neovim) має версію
0.10.4, якої недостатньо. Команди нижче встановлюють перевірений офіційний архів
0.11.5 для AMD64 або ARM64 з перевіркою SHA-256 із
[офіційного релізу](https://github.com/neovim/neovim/releases/tag/v0.11.5).

```sh
(
  set -eu
  nvim_version=0.11.5
  case "$(uname -m)" in
    x86_64)
      nvim_platform=linux-x86_64
      nvim_sha256=b2f91117be5b5ea39edd7297156dc2a4a8df4add6c95a90809a8df19e7ab6f52
      ;;
    aarch64|arm64)
      nvim_platform=linux-arm64
      nvim_sha256=ea4f9a31b11cc1477ff014aebb7b207684e7280f94ffa97abdab6cacd9b98519
      ;;
    *) printf '%s\n' 'Use the Neovim source-build instructions for this architecture.' >&2; exit 1 ;;
  esac
  nvim_prefix="$HOME/.local/opt/nvim-$nvim_version"
  if [ -e "$nvim_prefix" ]; then
    printf 'Already exists: %s; inspect it before reinstalling.\n' "$nvim_prefix" >&2
    exit 1
  fi
  nvim_download_dir=$(mktemp -d)
  trap 'rm -rf "$nvim_download_dir"' EXIT
  nvim_archive="nvim-$nvim_platform.tar.gz"
  curl -fL --retry 3 \
    "https://github.com/neovim/neovim/releases/download/v$nvim_version/$nvim_archive" \
    -o "$nvim_download_dir/$nvim_archive"
  (cd "$nvim_download_dir"; printf '%s  %s\n' "$nvim_sha256" "$nvim_archive" | sha256sum -c -)
  tar -xzf "$nvim_download_dir/$nvim_archive" -C "$nvim_download_dir"
  mkdir -p "$HOME/.local/opt" "$HOME/.local/bin"
  mv "$nvim_download_dir/nvim-$nvim_platform" "$nvim_prefix"
  if [ -e "$HOME/.local/bin/nvim" ] || [ -L "$HOME/.local/bin/nvim" ]; then
    mv "$HOME/.local/bin/nvim" "$HOME/.local/bin/nvim.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  ln -s "$nvim_prefix/bin/nvim" "$HOME/.local/bin/nvim"
) && {
  hash -r
  command -v nvim
  nvim --version | head -n 1
}
```

Увесь архів разом із runtime зберігається в `~/.local/opt/nvim-0.11.5`.
Системні файли Debian у `/usr/bin` не замінюються. Має вибиратися виконуваний файл
`~/.local/bin/nvim`, а рядок версії має містити `v0.11.5`. Якщо показано іншу версію,
перевір псевдоніми й порядок PATH через `type -a nvim`. Для інших архітектур
скористайся [офіційною інструкцією збирання](https://github.com/neovim/neovim/blob/v0.11.5/BUILD.md).

## 3. Встанови й вибери Nerd Font

Для піктограм потрібен Nerd Font, **вибраний у терміналі**, а не просто завантажений.
Достатньо однієї родини. Приклад встановлює UbuntuMono Nerd Font 3.4.0 для
поточного користувача зі збереженням наявних файлів шрифтів:

```sh
(
  set -eu
  font_archive=$(mktemp --suffix=.zip)
  trap 'rm -f "$font_archive"' EXIT
  curl -fL --retry 3 \
    https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/UbuntuMono.zip \
    -o "$font_archive"
  mkdir -p "$HOME/.local/share/fonts/UbuntuMonoNerdFont"
  unzip -nq "$font_archive" -d "$HOME/.local/share/fonts/UbuntuMonoNerdFont"
  fc-cache -f "$HOME/.local/share/fonts/UbuntuMonoNerdFont"
)
fc-match 'UbuntuMono Nerd Font Mono'
```

`fc-match` має показати `UbuntuMono Nerd Font Mono`, а не запасний шрифт на кшталт
DejaVu Sans Mono. Вибери цю точну назву в профілі термінала й відкрий його вікна
заново. Варіант Mono утримує піктограми в межах термінальних комірок.
Налаштування Alacritty наведене в кроці 6; можна вибрати іншу
[родину Nerd Fonts](https://www.nerdfonts.com/font-downloads). Для виправлення
відсутніх піктограм не потрібно перевстановлювати плагіни Neovim.

## 4. Клонуй конфігурацію й запусти Neovim

Перед заміною конфігурації закрий інші процеси Neovim. Команди нижче клонують `master`,
відкладають наявний конфіг у резервну копію й запускають Neovim; якщо клонування не
вдалося, наявний конфіг лишається на місці. Дані плагінів, сесії, історія
скасувань і кеш залишаються. Не видаляй `~/.local/share/nvim`, `~/.local/state/nvim`
чи `~/.cache/nvim` як звичайний крок встановлення.

```sh
(
  set -eu
  mkdir -p "$HOME/.config"
  git clone --branch master https://gitlab.com/orbisgloria/nvim-ide.git "$HOME/.config/nvim.new"
  if [ -e "$HOME/.config/nvim" ] || [ -L "$HOME/.config/nvim" ]; then
    mv "$HOME/.config/nvim" "$HOME/.config/nvim.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  mv "$HOME/.config/nvim.new" "$HOME/.config/nvim"
)
[ $? -eq 0 ] && nvim
```

Для фіксованої версії заміни `--branch master` на `--branch v2.7.0`; checkout тега
має відокремлений HEAD та оновлюється вибором іншого тега, а не через pull.
Перший запуск потребує інтернету для встановлення зафіксованих ревізій плагінів.
Дочекайся завершення. Відкрий вікно плагінів і віднови зафіксовані в репозиторії
ревізії плагінів:

```vim
:Lazy
:Lazy restore
```

Дочекайся завершення завдань, вийди через `:qa` і відкрий Neovim заново.
Плагіни — це не мовні сервери чи команди форматування: їх встановлюємо далі.
Уникай `:Lazy update` / `:Lazy sync` під час встановлення, якщо потрібні
перевірені ревізії з `lazy-lock.json`.


## 5. Додай пошук і потрібні мовні інструменти

Ripgrep уже встановлено в розділі 1. Команди оболонки виконуй у другому терміналі
або вийди з Neovim через `:qa`. Команди, які починаються з `:`, вводяться в Neovim.

### Середовища виконання

Для Python потрібні інтерпретатор і підтримка venv:

```sh
sudo apt install --no-install-recommends python3 python3-venv
```

Web-сервери мов, pyright і необов'язковий Copilot використовують Node.js. Для
актуальних пакунків потрібен **Node.js 22+**. Перевір `node --version`; якщо
сумісне середовище вже доступне графічним програмам, залиш його. Це необов'язкове
встановлення для користувача використовує **Node.js v24.22.1 LTS**, включно з npm,
і зберігає наявні користувацькі команди. Воно не замінює `/usr/bin/node` Debian.
[Офіційний список випусків](https://nodejs.org/en/about/previous-releases) пояснює
підтримку LTS; контрольні суми архівів взято з офіційного дистрибутива.

```sh
(
  set -eu
  node_version=v24.22.1
  case "$(uname -m)" in
    x86_64) node_platform=linux-x64; node_sha256=6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6 ;;
    aarch64|arm64) node_platform=linux-arm64; node_sha256=dbabf7a1cbf947e6059ffad2c27b80041db97dea1e553b62afdee7f13fca336e ;;
    *) printf '%s\n' 'Use the official Node.js installer for this architecture.' >&2; exit 1 ;;
  esac
  node_prefix="$HOME/.local/opt/node-$node_version"
  if [ -e "$node_prefix" ]; then
    printf 'Already exists: %s; inspect it before reinstalling.\n' "$node_prefix" >&2
    exit 1
  fi
  node_download_dir=$(mktemp -d)
  trap 'rm -rf "$node_download_dir"' EXIT
  node_archive="node-$node_version-$node_platform.tar.xz"
  curl -fL --retry 3 \
    "https://nodejs.org/dist/$node_version/$node_archive" \
    -o "$node_download_dir/$node_archive"
  (cd "$node_download_dir"; printf '%s  %s\n' "$node_sha256" "$node_archive" | sha256sum -c -)
  tar -xJf "$node_download_dir/$node_archive" -C "$node_download_dir"
  mkdir -p "$HOME/.local/opt" "$HOME/.local/bin"
  mv "$node_download_dir/node-$node_version-$node_platform" "$node_prefix"
  for executable in node npm npx; do
    if [ -e "$HOME/.local/bin/$executable" ] || [ -L "$HOME/.local/bin/$executable" ]; then
      mv "$HOME/.local/bin/$executable" "$HOME/.local/bin/$executable.bak.$(date +%Y%m%d-%H%M%S)"
    fi
    ln -s "$node_prefix/bin/$executable" "$HOME/.local/bin/$executable"
  done
) && {
  hash -r
  node --version
  npm --version
}
```

Повний каталог Node.js має залишатися разом. Посилання в `~/.local/bin` роблять
це середовище доступним сценарію запуску після налаштування PATH і повторного
входу із розділу 1. Якщо використовуєш nvm/fnm чи інший менеджер версій, вибраний
Node.js також має бути доступним програмам, які запускаються з меню.

### Підтримка редактора й мовні сервери

Відкрий `nvim` заново. Початковий набір для Python/Lua:

```vim
:ParsersInstall
:LspInstall pyright lua_ls
:MasonInstall ruff stylua
```

`:ParsersInstall` встановлює налаштований набір парсерів; для меншого набору є
`:TSInstall python lua`. Потрібні інтернет і компілятор C.
Мовні сервери можна вибирати окремо такими командами:

| Мова | Команда всередині Neovim |
| --- | --- |
| Python | `:LspInstall pyright` |
| JavaScript / TypeScript / JSX / TSX | `:LspInstall ts_ls emmet_ls` |
| Vue | `:LspInstall vue_ls ts_ls` |
| HTML / Django HTML | `:LspInstall html emmet_ls` |
| CSS / SCSS / Less | `:LspInstall cssls emmet_ls` |
| Go | `:LspInstall gopls` |
| C / C++ | `:LspInstall clangd` |
| Lua | `:LspInstall lua_ls` |
| Shell / Bash | `:LspInstall bashls` |
| JSON / JSONC | `:LspInstall jsonls` |
| YAML | `:LspInstall yamlls` |
| Dockerfile | `:LspInstall dockerls` |
| Markdown | `:LspInstall marksman` |

Для повного набору налаштованих серверів і основних зовнішніх форматерів:

```vim
:LanguageToolsInstall
:MasonInstall ruff prettierd stylua
```

`LanguageToolsInstall` встановлює сервери, але не Go/Python/Node.js, компілятори
чи всі форматери. `:Mason` показує перебіг встановлення й помилки; `:MasonLog` —
подробиці. Після встановлення перезапусти Neovim і відкрий справжній файл проєкту,
щоб відповідний клієнт міг під'єднатися.

### Форматери й системні інструменти мов

Це виконувані програми, а не додаткові плагіни Neovim. `:MasonInstall` вводиться
в Neovim, а `sudo apt install` — у терміналі. Обери потрібні рядки:

| Мова / файли | Встановлення форматера / інструментів |
| --- | --- |
| Python | `:MasonInstall ruff` |
| JavaScript / TypeScript / Vue / HTML / CSS / SCSS / Less / JSON / YAML / Markdown | `:MasonInstall prettierd` |
| Lua | `:MasonInstall stylua` |
| Go | `sudo apt install golang-go` |
| C / C++ | `sudo apt install clang-format` |
| Rust | `sudo apt install cargo rustfmt` |
| Shell / Bash | `sudo apt install shfmt` |

Для Go `gofmt` входить до набору інструментів Go, а `gopls` — окремий мовний
сервер. Для аналізу й форматування C/C++ встанови і `clangd`, і `clang-format`
(`sudo apt install clangd clang-format`). Rust наразі має вбудоване редагування
та форматування rustfmt; rust-analyzer не налаштований.

Типовий web-форматер — prettierd, який запускається лише при першому форматуванні.
За його відсутності редактор використовує Prettier CLI (`:MasonInstall prettier`
або залежність розробки проєкту). Для Node.js 20 використовуй сумісну версію
`:MasonInstall prettierd@0.28.0`; новіші випуски потребують Node.js 22+.
Локальна версія Prettier і налаштування проєкту враховуються. Перемикач CLI,
збереження абзаців Markdown і перезапуск фонового процесу після оновлення
залежностей описані в [налаштуваннях форматування](README.UK.md#форматування-та-заміна).

Для Django HTML зовнішнє форматування навмисно вимкнене; використовуй вбудовані
`=` / `gq`. Відступи Sass, TXT/RST та TOML/XML/INI/Make обробляються вбудованими
командами. Відсутність зовнішнього форматера для цих сценаріїв не є помилкою.

Для Python Ruff також може бути у власному середовищі проєкту:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install ruff
```

Глобальний pip або пакунок Python-провайдера не потрібні. Pyright аналізує
вибране середовище; `Пробіл cvc` вибирає інше. `Пробіл df` форматує поточний
документ. Форматування при збереженні необов'язкове (`Пробіл ds`). Відкрий
`Пробіл xH` / `:IdeHealth`, щоб побачити шляхи й відсутні вимоги вихідного проєкту.
Парсери й мовні інструменти не завантажуються від самого відкриття файла.

## 6. Необов'язково: окрема IDE у вікні Alacritty

Встанови Alacritty та інструменти меню програм:

```sh
sudo apt install --no-install-recommends alacritty desktop-file-utils
mkdir -p "$HOME/.config/alacritty"
```

Створи `~/.config/alacritty/alacritty.toml` із параметрами шрифту нижче. Якщо файл
уже є, збережи резервну копію та узгодь параметри з наявними таблицями font:
не дублюй таблиці й не перезаписуй решту налаштувань. Це типовий профіль Alacritty,
який використовується також іншими його вікнами.

```toml
[font]
size = 13.0

[font.normal]
family = "UbuntuMono Nerd Font Mono"
style = "Regular"

[font.bold]
family = "UbuntuMono Nerd Font Mono"
style = "Bold"

[font.italic]
family = "UbuntuMono Nerd Font Mono"
style = "Italic"

[font.bold_italic]
family = "UbuntuMono Nerd Font Mono"
style = "Bold Italic"
```

Встанови готовий скрипт запуску й пункт меню. Якщо файли з такими іменами вже
налаштовані під себе, спочатку збережи резервні копії. Пункт меню використовує
абсолютний шлях до скрипта:

```sh
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
install -m 755 "$HOME/.config/nvim/bin/nvim-ide" "$HOME/.local/bin/nvim-ide"
nvim_executable=$(readlink -f "$(command -v nvim)")
nvim_prefix=$(dirname "$(dirname "$nvim_executable")")
if [ -f "$nvim_prefix/share/icons/hicolor/128x128/apps/nvim.png" ]; then
  install -Dm644 "$nvim_prefix/share/icons/hicolor/128x128/apps/nvim.png" \
    "$HOME/.local/share/icons/hicolor/128x128/apps/nvim.png"
fi
desktop-file-install \
  --dir="$HOME/.local/share/applications" \
  --set-key=Exec --set-value="\"$HOME/.local/bin/nvim-ide\" %F" \
  --set-key=TryExec --set-value="$HOME/.local/bin/nvim-ide" \
  "$HOME/.config/nvim/extras/nvim-ide.desktop"
update-desktop-database "$HOME/.local/share/applications"
nvim-ide
```

Після повторного входу до графічної сесії знайди **Neovim IDE** в меню програм
і за бажанням закріпи на панелі. Скрипт відкриває власне розгорнуте вікно Alacritty
з класом `NVimIDE`; wmctrl чи окремий графічний редактор не потрібні.
Це та сама конфігурація, що й у консольного nvim, зі звичайними аргументами:

```sh
nvim-ide -p first.py second.py
nvim-ide --terminal first.py
```

### Додай гарячу клавішу Cinnamon

1. Виведи команду запуску в терміналі й скопіюй отриманий шлях у лапках:

```sh
printf '"%s"\n' "$HOME/.local/bin/nvim-ide"
```

2. Відкрий **Системні налаштування → Клавіатура → Комбінації клавіш → Власні
   комбінації** та натисни **Додати власне скорочення**.
3. Назви його **Neovim IDE**. Встав команду з кроку 1, наприклад
   `"/home/YOUR_USER/.local/bin/nvim-ide"`, і натисни **Додати**.
4. Вибери нове скорочення, двічі натисни на **не призначено** у списку
   прив'язок і натисни вільну комбінацію, наприклад **Super+Shift+N**.
5. Закрий налаштування й натисни комбінацію. Має відкритися максимізоване
   вікно IDE. За бажанням закріпи **Neovim IDE** з меню програм на панелі.

Скорочення ОС запускає редактор і незалежне від leader-комбінацій Neovim.
У команді скорочення використовуй повний шлях замість `~` або `$HOME`.
В іншому середовищі додай цю саму команду до його власних скорочень запуску
програм. Шрифти й параметри вікна описані в
[посібнику Alacritty](https://alacritty.org/config-alacritty.html).

### Вибери тему редактора

Налаштовано шість сімейств тем: **Catppuccin**, **Tokyo Night**, **Gruvbox
Material**, **Kanagawa**, **Nord** і **One Dark**, із кількома варіантами.
Типова тема — **Catppuccin Mocha**. Neovim також пропонує вбудовані теми.

- `Пробіл ut` переглядає й вибирає тему на поточний сеанс; Esc скасовує перегляд.
- `Пробіл us` вибирає й зберігає тему для наступних запусків.
- `Пробіл ui` показує активну тему.

**`(default)`** завжди позначає тему, задану через `default_theme` у
`lua/config/theme.lua`, зараз це **Catppuccin Mocha**. Зміна теми на поточний
сеанс чи збереження власного вибору не переносить цю позначку. Головна сторінка центрується
в панелі preview. Для палітри потрібен true colour у терміналі, для піктограм —
Nerd Font; тема Neovim не встановлює шрифт термінала.

## 7. Під'єднай системний буфер обміну

Перевір тип графічної сесії:

```sh
printf '%s\n' "$XDG_SESSION_TYPE"
```

Для X11, зокрема Cinnamon X11, встанови:

```sh
sudo apt install --no-install-recommends xclip
```

Для Wayland встанови:

```sh
sudo apt install --no-install-recommends wl-clipboard
```

Після встановлення провайдера перезапусти Neovim. Перевір його через
`:checkhealth vim.provider`; `"+yy` копіює рядок до системного буфера.
Для SSH потрібне окреме рішення: саме встановлення xclip на сервері без графічної
сесії не під'єднає його до буфера обміну локального робочого столу.

## 8. Необов'язково: правильні кольори у tmux

Встанови tmux і розширені описи терміналів:

```sh
sudo apt install --no-install-recommends tmux ncurses-term
infocmp tmux-256color >/dev/null
```

Додай цей рядок до наявного `~/.tmux.conf`, зберігаючи інші параметри:

```tmux
source-file ~/.config/nvim/extras/tmux.conf
```

Якщо сервер tmux уже працює, перечитай налаштування та перевір можливості клієнта:

```sh
tmux source-file "$HOME/.tmux.conf"
tmux display-message -p '#{client_termname} #{client_termfeatures}'
```

Від'єднай і повторно під'єднай клієнт, потім створи **нову панель**: старі панелі
зберігають попередній TERM. Фрагмент використовує всередині `tmux-256color` та
оголошує RGB для клієнтів Alacritty й xterm-256color. Для іншого зовнішнього
термінала додай його справжнє ім'я. Не підміняй TERM глобально в налаштуваннях
оболонки. Для SSH опис terminfo потрібен також на віддаленому хості.
Додаткові випадки описано у [FAQ tmux](https://github.com/tmux/tmux/wiki/FAQ).

## 9. Перевір результат і підтримуй встановлення

У терміналі:

```sh
command -v nvim
nvim --version | head -n 1
rg --version | head -n 1
cc --version | head -n 1
fc-match 'UbuntuMono Nerd Font Mono'
```

У Neovim:

```vim
:checkhealth nvim_ide
:checkhealth vim.provider
:checkhealth vim.lsp
:checkhealth nvim-treesitter
```

Почни з `:IdeHealth` (`Пробіл xH`): `/` фільтрує обидві мови, `r` оновлює,
`e` / `u` перемикають англійську/українську, `q` закриває. Вікно показує
вибраний форматер і рекомендації встановлення, але не запускає й не встановлює
інструментів.

Перед перевіркою LSP відкрий файл мови, для якої встановлено сервер. Відсутність
необов'язкових серверів чи форматерів у звіті не заважає редагуванню іншими мовами.
Мають працювати стартовий екран, піктограми, провідник `Пробіл be` та довідка
`Пробіл h`. Віртуальна консоль Linux має обмеженіші шрифти й кольори, ніж
графічний емулятор термінала.

Щоб оновити чисту робочу копію master після перегляду змін:

```sh
git -C "$HOME/.config/nvim" pull --ff-only
```

Збережи власні зміни й резервну копію конфігурації до перевірки оновлення.
Перезапусти Neovim і віднови зафіксовані в репозиторії версії плагінів:

```vim
:Lazy restore
```

Після зміни ревізій плагінів онови встановлені парсери через `:TSUpdate`.
`:Lazy update` змінює залежності та є окремим оновленням, а не обов'язковим кроком
встановлення. Якщо оновлення змінило шаблони скрипта запуску чи пункту меню,
скопіюй їх повторно. Клавіші, українські розкладки й щоденна робота описані в
[README.UK.md](README.UK.md).
