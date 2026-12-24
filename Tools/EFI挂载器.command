#!/bin/bash
# ============================================================
#  EFI 分区挂载器（双击运行版）  v1.1.0
#  适用系统: macOS / Linux
#  在访达中双击本文件即可运行；也可在终端执行:
#      bash EFI挂载器.command -l        # 非交互列出分区
#      bash EFI挂载器.command -m        # 非交互挂载
#      bash EFI挂载器.command -u        # 非交互卸载
# ============================================================
set -uo pipefail

VERSION="1.1.0"
OS="$(uname -s)"
LINUX_EFI_GPT="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
RESULT_MP=""

if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YEL=$'\033[33m'; C_BLU=$'\033[36m'; C_OFF=$'\033[0m'
else
  C_RED=''; C_GRN=''; C_YEL=''; C_BLU=''; C_OFF=''
fi

info() { printf '%s\n' "$*"; }
ok()   { printf '%s\n' "${C_GRN}$*${C_OFF}"; }
warn() { printf '%s\n' "${C_YEL}$*${C_OFF}"; }
err()  { printf '%s\n' "${C_RED}$*${C_OFF}" >&2; }
title(){ printf '%s\n' "${C_BLU}$*${C_OFF}"; }

# ---------- 提权：能不用 sudo 就不用，需要时自动请求密码 ----------
as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif "$@" 2>/dev/null; then
    return 0
  else
    sudo "$@"
  fi
}

open_dir() {
  if [ "$OS" = "Darwin" ]; then
    open "$1" >/dev/null 2>&1 || true
  else
    xdg-open "$1" >/dev/null 2>&1 || true
  fi
}

# ====================== macOS ======================
mac_list_devs() {
  local out
  if ! out="$(diskutil list 2>&1)"; then
    case "$out" in
      *"not permitted"*|*"Operation not permitted"*|*"must be run as root"*)
        err "无法读取磁盘信息：当前身份权限不足。"
        err "请在「终端」里直接运行，按提示输入开机密码。" ;;
      *) err "无法读取磁盘信息，diskutil 执行失败，请重试。" ;;
    esac
    return 1
  fi
  printf '%s\n' "$out" |
    awk '/^[[:space:]]*[0-9]+:[[:space:]]+EFI/ {print $NF}' |
    grep -E '^disk[0-9]+s[0-9]+$' | sort -u || true
  return 0
}

mac_dev_size() {
  local s
  s="$(diskutil info "$1" 2>/dev/null | awk -F':[[:space:]]*' '/Disk Size:/ {print $2; exit}')"
  s="$(printf '%s' "$s" | sed 's/[[:space:]]*(.*$//')"
  printf '%s\n' "${s:-未知}"
}

mac_mount_point() {
  local dev="$1" mp=""
  mp="$(diskutil info -plist "$dev" 2>/dev/null | plutil -extract MountPoint raw -o - - 2>/dev/null)"
  case "$mp" in
    ""|"/"|"Not mounted"*|"Not applicable"*) return 0 ;;
  esac
  printf '%s\n' "$mp"
}

mac_mount() {
  local dev="$1" mp
  mp="$(mac_mount_point "$dev")"
  if [ -n "$mp" ]; then
    RESULT_MP="$mp"; warn "分区 $dev 已经挂载在 $mp。"; return 0
  fi
  as_root diskutil mount "$dev" >/dev/null || true
  mp="$(mac_mount_point "$dev")"
  [ -n "$mp" ] || { err "挂载 $dev 失败：设备不可用、格式不受支持或被其他程序占用。"; return 1; }
  RESULT_MP="$mp"
  return 0
}

mac_umount() {
  local dev="$1" mp
  mp="$(mac_mount_point "$dev")"
  [ -n "$mp" ] || { warn "分区 $dev 当前未挂载，无需卸载。"; return 0; }
  as_root diskutil unmount "$dev" >/dev/null || true
  mp="$(mac_mount_point "$dev")"
  if [ -n "$mp" ]; then
    err "卸载 $dev 失败：$mp 可能仍被程序占用（例如终端当前就在该目录里）。"
    err "关掉占用程序后再试，或手动执行：sudo diskutil unmount force $dev"
    return 1
  fi
  ok "已卸载 $dev"
  return 0
}

# ====================== Linux ======================
linux_list_devs() {
  if ! command -v lsblk >/dev/null 2>&1; then
    err "未找到 lsblk 命令（属于 util-linux），无法枚举分区。"; return 1
  fi
  local out=""
  out="$(lsblk -rno NAME,FSTYPE,PARTTYPE 2>/dev/null |
    awk -v g="$LINUX_EFI_GPT" 'tolower($3)==g {print "/dev/"$1}')"
  if [ -z "$out" ]; then
    out="$(lsblk -rno NAME,FSTYPE,PARTLABEL 2>/dev/null |
      awk 'tolower($2) ~ /^(vfat|fat|fat32|msdos)$/ && tolower($3) ~ /efi|esp/ {print "/dev/"$1}')"
  fi
  if [ -z "$out" ]; then
    out="$(lsblk -rno NAME,MOUNTPOINT 2>/dev/null |
      awk '$2=="/boot/efi" || $2=="/efi" {print "/dev/"$1}')"
  fi
  printf '%s\n' "$out" | sed '/^$/d'
  return 0
}

linux_dev_size() {
  local s
  s="$(lsblk -rno NAME,SIZE "${1#/dev/}" 2>/dev/null | awk 'NR==1 {print $2}')"
  printf '%s\n' "${s:-未知}"
}

linux_mount_point() {
  lsblk -rno NAME,MOUNTPOINT 2>/dev/null | awk -v d="${1#/dev/}" '$1==d {print $2; exit}'
}

linux_mount() {
  local dev="$1" mp="${2:-}" cur
  cur="$(linux_mount_point "$dev")"
  if [ -n "$cur" ]; then
    RESULT_MP="$cur"; warn "分区 $dev 已经挂载在 $cur。"; return 0
  fi
  if [ -z "$mp" ]; then
    if [ -d /boot/efi ] && ! mountpoint -q /boot/efi 2>/dev/null; then
      mp="/boot/efi"
    else
      mp="/mnt/efi"
    fi
  fi
  [ -d "$mp" ] || as_root mkdir -p "$mp" || { err "无法创建挂载点 $mp"; return 1; }
  if ! as_root mount "$dev" "$mp"; then
    err "挂载 $dev 到 $mp 失败：分区可能正被占用或不是有效 FAT 分区。"; return 1
  fi
  RESULT_MP="$mp"
  return 0
}

linux_umount() {
  local dev="$1" mp
  mp="$(linux_mount_point "$dev")"
  [ -n "$mp" ] || { warn "分区 $dev 当前未挂载，无需卸载。"; return 0; }
  if ! as_root umount "$mp"; then
    err "卸载 $mp 失败：可能仍有进程占用该目录。"; return 1
  fi
  ok "已卸载 $dev（$mp）"
  return 0
}

# ====================== 调度 ======================
list_devs()       { if [ "$OS" = "Darwin" ]; then mac_list_devs; else linux_list_devs; fi; }
dev_mount_point() { if [ "$OS" = "Darwin" ]; then mac_mount_point "$1"; else linux_mount_point "$1"; fi; }
dev_size()        { if [ "$OS" = "Darwin" ]; then mac_dev_size "$1"; else linux_dev_size "$1"; fi; }
do_mount()        { if [ "$OS" = "Darwin" ]; then mac_mount "$1"; else linux_mount "$1" "${2:-}"; fi; }
do_umount()       { if [ "$OS" = "Darwin" ]; then mac_umount "$1"; else linux_umount "$1"; fi; }

# ====================== 非交互模式 ======================
usage() {
  cat <<EOF
EFI 分区挂载器 v${VERSION}

用法: bash $(basename "$0") [动作] [选项]

动作:
  -m, --mount        挂载 EFI（默认）
  -u, --umount       卸载 EFI
  -l, --list         列出 EFI 分区状态
  -h, --help         显示帮助
  -v, --version      版本号

选项:
  -d, --device <设备>    指定分区（macOS: disk0s1 / Linux: /dev/nvme0n1p1）
  -p, --mountpoint <目录> 指定挂载点（仅 Linux）
  -o, --open             挂载后打开目录

不带任何参数（或在访达中双击）时进入交互菜单。
EOF
}

list_all() {
  local devs dev mp state n=0
  devs="$(list_devs)" || return 1
  if [ -z "$devs" ]; then
    warn "未检测到 EFI 分区。若目标是外接盘或双系统磁盘，请先确认磁盘已连接。"
    return 1
  fi
  info "检测到的 EFI 分区："
  for dev in $devs; do
    n=$((n + 1))
    mp="$(dev_mount_point "$dev")"
    if [ -n "$mp" ]; then state="已挂载 → $mp"; else state="未挂载"; fi
    printf '  %d) %-16s %-10s %s\n' "$n" "$dev" "$(dev_size "$dev")" "$state"
  done
  return 0
}

plan_device() {
  # 输出唯一 EFI 设备；多个时返回 2，无返回 1
  local devs count
  devs="$(list_devs)" || return 1
  count=$(printf '%s\n' "$devs" | sed '/^$/d' | wc -l | tr -d ' ')
  [ "$count" -eq 0 ] && return 1
  [ "$count" -gt 1 ] && return 2
  printf '%s\n' "$devs" | sed '/^$/d' | head -n 1
}

if [ $# -gt 0 ]; then
  ACTION="mount"; DEVICE=""; MNT=""; OPEN_AFTER=0
  while [ $# -gt 0 ]; do
    case "$1" in
      -m|--mount)            ACTION="mount" ;;
      -u|--umount|--unmount) ACTION="umount" ;;
      -l|--list)             ACTION="list" ;;
      -d|--device)           shift; [ $# -gt 0 ] || { err "-d 缺少设备名。"; exit 2; }; DEVICE="$1" ;;
      --device=*)            DEVICE="${1#*=}" ;;
      -p|--mountpoint)       shift; [ $# -gt 0 ] || { err "-p 缺少目录。"; exit 2; }; MNT="$1" ;;
      --mountpoint=*)        MNT="${1#*=}" ;;
      -o|--open)             OPEN_AFTER=1 ;;
      -h|--help)             usage; exit 0 ;;
      -v|--version)          info "efi-mount v$VERSION"; exit 0 ;;
      *)                     err "未知参数: $1"; usage; exit 2 ;;
    esac
    shift
  done

  case "$OS" in
    Darwin|Linux) ;;
    *) err "当前系统（$OS）不受支持，仅适用于 macOS 与 Linux。"; exit 1 ;;
  esac

  if [ "$ACTION" = "list" ]; then list_all; exit $?; fi

  if [ -z "$DEVICE" ]; then
    if [ "$ACTION" = "umount" ]; then
      mnt_count=0
      for d in $(list_devs); do
        if [ -n "$(dev_mount_point "$d")" ]; then
          mnt_count=$((mnt_count + 1)); DEVICE="$d"
        fi
      done
      [ "$mnt_count" -eq 0 ] && { warn "当前没有已挂载的 EFI 分区。"; exit 0; }
      if [ "$mnt_count" -gt 1 ]; then
        info "存在多个已挂载的 EFI 分区，请用 -d 指定要卸载的那个："
        list_all
        exit 2
      fi
    else
      DEVICE="$(plan_device)" || { list_all; exit 2; }
    fi
  fi

  if [ "$OS" = "Darwin" ]; then
    diskutil info "$DEVICE" >/dev/null 2>&1 || { err "设备 $DEVICE 不存在。"; exit 1; }
  else
    [ -b "$DEVICE" ] || { err "设备 $DEVICE 不存在。"; exit 1; }
  fi

  if [ "$ACTION" = "mount" ]; then
    info "正在挂载 $DEVICE ..."
    do_mount "$DEVICE" "$MNT" || exit 1
    ok "挂载成功：$DEVICE → $RESULT_MP"
    if [ "$OPEN_AFTER" -eq 1 ] && [ -n "$RESULT_MP" ]; then open_dir "$RESULT_MP"; fi
  else
    info "正在卸载 $DEVICE ..."
    do_umount "$DEVICE" || exit 1
  fi
  exit 0
fi

# ====================== 交互菜单（双击进入） ======================
printf '\033]0;EFI 分区挂载器\007'
pause() { printf '\n按回车键继续...'; read -r _ || true; }

show_status() {
  local devs dev mp
  devs="$(list_devs)" || return 1
  if [ -z "$devs" ]; then
    warn "  当前未检测到 EFI 分区"
    return 0
  fi
  for dev in $devs; do
    mp="$(dev_mount_point "$dev")"
    if [ -n "$mp" ]; then
      printf '   %-16s %-10s %s\n' "$dev" "$(dev_size "$dev")" "已挂载 → $mp"
    else
      printf '   %-16s %-10s %s\n' "$dev" "$(dev_size "$dev")" "未挂载"
    fi
  done
  return 0
}

pick_device() {
  # $1=1 只要未挂载的 / $1=2 只要已挂载的；结果写入 PICKED
  local mode="$1" devs dev mp n=0 idx=0 choice
  PICKED=""
  devs="$(list_devs)" || return 1
  [ -n "$devs" ] || { warn "未检测到 EFI 分区。"; return 1; }
  echo
  for dev in $devs; do
    n=$((n + 1))
    mp="$(dev_mount_point "$dev")"
    if [ "$mode" -eq 2 ] && [ -z "$mp" ]; then n=$((n - 1)); continue; fi
    idx=$((idx + 1))
    if [ -n "$mp" ]; then
      printf '  %d) %-16s %-10s 已挂载 → %s\n' "$idx" "$dev" "$(dev_size "$dev")" "$mp"
    else
      printf '  %d) %-16s %-10s 未挂载\n' "$idx" "$dev" "$(dev_size "$dev")"
    fi
  done
  if [ "$idx" -eq 0 ]; then
    warn "没有符合条件的分区。"
    return 1
  fi
  if [ "$idx" -eq 1 ]; then
    dev="$(printf '%s\n' "$devs" | sed '/^$/d' | head -n 1)"
    PICKED="$dev"
    return 0
  fi
  printf '请输入序号（1-%d）: ' "$idx"
  read -r choice || return 1
  case "$choice" in
    ''|*[!0-9]*) err "输入无效。"; return 1 ;;
  esac
  [ "$choice" -ge 1 ] && [ "$choice" -le "$idx" ] || { err "序号超出范围。"; return 1; }
  PICKED="$(printf '%s\n' "$devs" | sed '/^$/d' | sed -n "${choice}p")"
  [ -n "$PICKED" ]
}

action_mount() {
  local devs count
  devs="$(list_devs)" || { pause; return; }
  count=$(printf '%s\n' "$devs" | sed '/^$/d' | wc -l | tr -d ' ')
  if [ "$count" -eq 0 ]; then
    warn "未检测到 EFI 分区。"; pause; return
  fi
  pick_device 1 || { pause; return; }
  echo
  info "正在挂载 $PICKED ...（如需密码，请在此输入开机密码）"
  if do_mount "$PICKED" ""; then
    ok "挂载成功：$PICKED"
    ok "位置：$RESULT_MP"
    printf '是否打开该目录？(y/N) '
    read -r ans || ans=""
    case "$ans" in
      y|Y|yes|YES) open_dir "$RESULT_MP"; info "已打开 $RESULT_MP" ;;
    esac
  fi
  pause
}

action_umount() {
  local devs mounted n dev
  devs="$(list_devs)" || { pause; return; }
  mounted=""
  for dev in $devs; do
    [ -n "$(dev_mount_point "$dev")" ] && mounted="$mounted $dev"
  done
  mounted="$(printf '%s' "$mounted" | sed 's/^ *//')"
  n=$(printf '%s\n' "$mounted" | sed '/^$/d' | wc -l | tr -d ' ')
  if [ "$n" -eq 0 ]; then
    warn "当前没有已挂载的 EFI 分区。"; pause; return
  fi
  pick_device 2 || { pause; return; }
  echo
  info "正在卸载 $PICKED ..."
  do_umount "$PICKED"
  pause
}

while true; do
  clear 2>/dev/null || true
  title "============================================================"
  title "              EFI 分区挂载器   v$VERSION"
  title "============================================================"
  if [ "$OS" = "Darwin" ]; then
    info " 系统: macOS"
  else
    info " 系统: Linux"
  fi
  info " 当前状态:"
  show_status
  info "------------------------------------------------------------"
  info "  1) 挂载 EFI 分区"
  info "  2) 卸载 EFI 分区"
  info "  3) 刷新状态"
  info "  0) 退出"
  info "------------------------------------------------------------"
  printf '请选择操作 [0-3]: '
  if ! read -r opt; then break; fi
  case "$opt" in
    1) action_mount ;;
    2) action_umount ;;
    3) ;;
    0|q|Q|exit) break ;;
    *) warn "无效选择，请输入 0-3。"; sleep 1 ;;
  esac
done

echo
info "已退出。"
if [ "$OS" = "Darwin" ]; then
  for d in $(list_devs 2>/dev/null); do
    if [ -n "$(dev_mount_point "$d")" ]; then
      warn "提示：$d 仍处于挂载状态，可再次运行本程序选择「卸载 EFI 分区」。"
    fi
  done
fi
printf '按回车键关闭窗口...'
read -r _ || true
exit 0
