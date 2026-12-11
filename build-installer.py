files = [
 ("/usr/share/ucode/luci/template/themes/bobr/header.ut", "luci-theme-bobr/ucode/template/themes/bobr/header.ut"),
 ("/usr/share/ucode/luci/template/themes/bobr/footer.ut", "luci-theme-bobr/ucode/template/themes/bobr/footer.ut"),
 ("/usr/share/ucode/luci/template/themes/bobr/sysauth.ut", "luci-theme-bobr/ucode/template/themes/bobr/sysauth.ut"),
 ("/www/luci-static/bobr/cascade.css", "luci-theme-bobr/htdocs/luci-static/bobr/cascade.css"),
 ("/www/luci-static/bobr/names.js", "luci-theme-bobr/htdocs/luci-static/bobr/names.js"),
 ("/www/luci-static/resources/menu-bobr.js", "luci-theme-bobr/htdocs/luci-static/resources/menu-bobr.js"),
 ("/www/luci-static/resources/view/bobr/dashboard.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/dashboard.js"),
 ("/www/luci-static/resources/view/bobr/wizard.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/wizard.js"),
 ("/www/luci-static/resources/view/bobr/wifi.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/wifi.js"),
 ("/www/luci-static/resources/view/bobr/internet.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/internet.js"),
 ("/www/luci-static/resources/view/bobr/devices.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/devices.js"),
 ("/www/luci-static/resources/bobr/common.js", "luci-theme-bobr/htdocs/luci-static/resources/bobr/common.js"),
 ("/www/luci-static/resources/bobr/oui.js", "luci-theme-bobr/htdocs/luci-static/resources/bobr/oui.js"),
 ("/www/luci-static/resources/view/bobr/update.js", "luci-theme-bobr/htdocs/luci-static/resources/view/bobr/update.js"),
 ("/usr/libexec/bobr-update", "luci-theme-bobr/root/usr/libexec/bobr-update"),
 ("/usr/libexec/bobr-guard", "luci-theme-bobr/root/usr/libexec/bobr-guard"),
 ("/usr/share/luci/menu.d/luci-app-bobr-dashboard.json", "luci-theme-bobr/root/usr/share/luci/menu.d/luci-app-bobr-dashboard.json"),
 ("/usr/share/rpcd/acl.d/luci-app-bobr-dashboard.json", "luci-theme-bobr/root/usr/share/rpcd/acl.d/luci-app-bobr-dashboard.json"),
 ("/www/luci-static/bobr/manifest.json", "luci-theme-bobr/htdocs/luci-static/bobr/manifest.json"),
]
# Картинки (иконка приложения на экране «Домой»): кладутся в установщик как base64
binfiles = [
 ("/www/luci-static/bobr/icon-180.png", "luci-theme-bobr/htdocs/luci-static/bobr/icon-180.png"),
 ("/www/luci-static/bobr/icon-192.png", "luci-theme-bobr/htdocs/luci-static/bobr/icon-192.png"),
 ("/www/luci-static/bobr/icon-512.png", "luci-theme-bobr/htdocs/luci-static/bobr/icon-512.png"),
]
out = ['#!/bin/sh',
'# Тема «Бобр» для LuCI (OpenWrt 23.05 – 25.12) + Панель в духе Keenetic + русский язык.',
'# Установка:  sh install-bobr-theme.sh        Откат на стандартную тему:  sh install-bobr-theme.sh --remove',
'# Без установки русского языка:  BOBR_NO_RU=1 sh install-bobr-theme.sh',
'set -e',
'if [ "$1" = "--remove" ]; then',
'  uci set luci.main.mediaurlbase=/luci-static/bootstrap; uci -q delete luci.themes.Bobr || true; uci commit luci',
'  rm -rf /usr/share/ucode/luci/template/themes/bobr /www/luci-static/bobr /www/luci-static/resources/menu-bobr.js \\',
'         /www/luci-static/resources/view/bobr /www/luci-static/resources/bobr /usr/share/luci/menu.d/luci-app-bobr-dashboard.json \\',
'         /usr/share/rpcd/acl.d/luci-app-bobr-dashboard.json /usr/libexec/bobr-update /usr/libexec/bobr-guard /etc/bobr-theme.sha /etc/bobr-ru-skip /tmp/luci-*',
'  sed -i "/bobr-guard/d" /etc/crontabs/root 2>/dev/null || true; /etc/init.d/cron restart >/dev/null 2>&1 || true',
'  nft delete table inet bobr_guard 2>/dev/null || true',
'  /etc/init.d/rpcd restart',
'  echo "Тема и Панель удалены, включена стандартная тема. Обновите страницу роутера."; exit 0',
'fi',
'[ -f /www/luci-static/bootstrap/cascade.css ] || { echo "Нет стандартной темы bootstrap: apk add luci-theme-bootstrap (на OpenWrt до 25.12: opkg install luci-theme-bootstrap)"; exit 1; }',
'umask 022',
'mkdir -p /usr/share/ucode/luci/template/themes/bobr /www/luci-static/bobr /www/luci-static/resources/bobr /www/luci-static/resources/view/bobr /www/luci-static/resources/bobr /usr/share/luci/menu.d /usr/share/rpcd/acl.d /usr/libexec']
import hashlib
BUILD = hashlib.sha1(b''.join(open(src, 'rb').read() for _, src in files)).hexdigest()[:10]
for dst, src in files:
    body = open(src).read().replace('__BOBR_BUILD__', BUILD)
    assert 'BOBR_EOF' not in body
    out += [f"cat > {dst} <<'BOBR_EOF'", body.rstrip('\n'), 'BOBR_EOF']
import base64, textwrap
out += [
'# base64 -d есть не во всех сборках BusyBox; тогда декодируем через ucode (он есть в OpenWrt 23.05)',
'bobr_unb64() {',
'  if command -v base64 >/dev/null 2>&1; then base64 -d > "$1"',
"  else ucode -e 'import { stdin, stdout } from \"fs\"; stdout.write(b64dec(replace(stdin.read(\"all\"), /[^A-Za-z0-9+\\/=]/g, \"\")));' > \"$1\"; fi",
'}',
'bobr_check() { [ "$(wc -c < "$1" 2>/dev/null)" = "$2" ] || { echo "    Иконка $1 не распаковалась — тема работает, но без иконки приложения."; rm -f "$1"; }; }']
for dst, src in binfiles:
    data = open(src, 'rb').read()
    out += [f"bobr_unb64 {dst} <<'BOBR_B64' || true"] + textwrap.wrap(base64.b64encode(data).decode(), 76) + ['BOBR_B64', f'bobr_check {dst} {len(data)}']
out += [
'chmod 755 /usr/share/ucode/luci/template/themes/bobr /www/luci-static/bobr /www/luci-static/resources/bobr /www/luci-static/resources/view/bobr',
'chmod 644 ' + ' '.join(d for d, _ in files if not d.startswith('/usr/libexec/')),
'chmod 755 /usr/libexec/bobr-update /usr/libexec/bobr-guard',
'[ -f /etc/config/bobr_guard ] || : > /etc/config/bobr_guard',
'mkdir -p /etc/crontabs; grep -qs bobr-guard /etc/crontabs/root || echo "* * * * * /usr/libexec/bobr-guard apply >/dev/null 2>&1" >> /etc/crontabs/root',
'/etc/init.d/cron enable >/dev/null 2>&1 || true; /etc/init.d/cron restart >/dev/null 2>&1 || true',
'/usr/libexec/bobr-guard apply quick >/dev/null 2>&1 || true',
'# Русский язык: перевод LuCI и всех установленных приложений luci-app-*',
'bobr_ru() {',
'  [ "$BOBR_NO_RU" = 1 ] && return 0',
'  if command -v apk >/dev/null 2>&1; then',
'    bobr_add() { apk add "$1" >/dev/null 2>&1; }; bobr_list() { apk info 2>/dev/null; }; bobr_upd() { apk update >/dev/null 2>&1; }',
'  elif command -v opkg >/dev/null 2>&1; then',
'    bobr_add() { opkg install "$1" >/dev/null 2>&1; }; bobr_list() { opkg list-installed 2>/dev/null | cut -d" " -f1; }; bobr_upd() { opkg update >/dev/null 2>&1; }',
'  else return 0; fi',
'  have=$(bobr_list); need=""',
'  for p in luci-i18n-base-ru $(echo "$have" | sed -nE "s/^luci-app-(.+)$/luci-i18n-\\1-ru/p" | sort -u); do',
'    echo "$have" | grep -qx "$p" || grep -qx "$p" /etc/bobr-ru-skip 2>/dev/null || need="$need $p"',
'  done',
'  case "$(uci -q get luci.main.lang)" in ""|auto) uci set luci.main.lang=ru ;; esac',
'  if [ -z "$need" ]; then echo "Русский язык уже установлен."; return 0; fi',
'  echo "Ставлю русский язык (нужен интернет на роутере)..."',
'  if ! bobr_upd; then',
'    echo "    Нет доступа к репозиторию OpenWrt: русский язык не установлен. Тема работает, запустите установщик ещё раз, когда появится интернет."',
'    return 0',
'  fi',
'  ok=""; for p in $need; do',
'    if bobr_add "$p"; then ok="$ok ${p#luci-i18n-}"; else echo "$p" >> /etc/bobr-ru-skip; fi',
'  done',
'  if [ -n "$ok" ]; then echo "    Русский язык добавлен:$ok" | sed "s/-ru//g"; else echo "    Для новых приложений перевода в репозитории нет."; fi',
'}',
'bobr_ru || true',
'uci set luci.themes.Bobr=/luci-static/bobr',
'uci set luci.main.mediaurlbase=/luci-static/bobr',
'uci commit luci',
'rm -rf /tmp/luci-*',
'/etc/init.d/rpcd restart',
'echo "Готово: тема «Бобр» и Панель установлены."',
'echo "Выйдите из веб-интерфейса и войдите снова, затем обновите страницу: Cmd+Shift+R."',
'echo "Поставили новое приложение LuCI? Запустите установщик ещё раз, чтобы перевести и его."',
'echo "Вернуть стандартную тему:  sh /root/install-bobr-theme.sh --remove"']
open('install-bobr-theme.sh','w').write('\n'.join(out)+'\n')
