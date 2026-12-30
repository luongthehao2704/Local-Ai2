#!/bin/bash

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
NC='\033[0m'

MIN_OLLAMA="0.40.13"   # bản tối thiểu để chạy các model mới (lfm3...)
PORT=11434

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

die() { echo -e "${RED}❌ $1${NC}"; exit 1; }

case "$(uname -m)" in
    x86_64)        ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *)             die "CPU không được hỗ trợ: $(uname -m)" ;;
esac

ollama_version() {
    ollama -v 2>&1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | tail -n 1
}

version_lt() {
    [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)" = "$1" ]
}

install_cloudflared() {
    echo -e "⏳ Đang tải Cloudflared..."
    local url="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${ARCH}.deb"
    if curl -fsSL "$url" -o /tmp/cloudflared.deb && $SUDO dpkg -i /tmp/cloudflared.deb >/dev/null; then
        echo -e "${GREEN}✔ Đã cài xong Cloudflared.${NC}"
    else
        echo -e "${RED}⚠ Lỗi cài Cloudflared, sẽ không có link từ xa.${NC}"
    fi
    rm -f /tmp/cloudflared.deb
}

install_ollama() {
    echo -e "⏳ Đang tải Ollama (hơn 1.5 GB, có thể mất vài phút)..."
    local url="https://ollama.com/download/ollama-linux-${ARCH}.tar.zst"
    local prefix="/usr"
    # Nếu đã cài ở /usr/local thì cập nhật đúng chỗ đó
    [ "$(command -v ollama)" = "/usr/local/bin/ollama" ] && prefix="/usr/local"

    curl -fL "$url" -o /tmp/ollama.tar.zst || { rm -f /tmp/ollama.tar.zst; return 1; }
    zstd -tq /tmp/ollama.tar.zst || { rm -f /tmp/ollama.tar.zst; return 1; }
    $SUDO rm -rf "${prefix}/lib/ollama"
    $SUDO tar --zstd -C "$prefix" -xf /tmp/ollama.tar.zst || return 1
    rm -f /tmp/ollama.tar.zst
    hash -r
}

clear 2>/dev/null
echo -e "${CYAN}================================================================${NC}"
echo -e "${GREEN}     🤖 THYOCLOUD AI LAB - KHO 26 MODEL ĐA THỂ LOẠI (2026)      ${NC}"
echo -e "${CYAN}================================================================${NC}"

# 1. Kiểm tra phần cứng
echo -e "${YELLOW}[1/3] Kiểm tra phần cứng phiên hiện tại...${NC}"
echo -e "CPU: $(nproc) vCPU | RAM trống: $(free -h | awk 'NR==2{print $7}') / $(free -h | awk 'NR==2{print $2}') | Ổ cứng trống: $(df -h / | awk 'NR==2{print $4}')"

# 2. Cài công cụ
echo -e "\n${YELLOW}[2/3] Cài đặt công cụ nền tảng, Cloudflared & Ollama...${NC}"
$SUDO apt-get update -qq || echo -e "${YELLOW}⚠ apt-get update có lỗi, vẫn thử cài tiếp...${NC}"
$SUDO apt-get install -y -qq curl zstd tar procps || die "Không cài được công cụ nền tảng."

command -v cloudflared &> /dev/null || install_cloudflared

if ! command -v ollama &> /dev/null; then
    install_ollama && command -v ollama &> /dev/null || die "Lỗi cài Ollama! Kiểm tra mạng và ổ cứng."
elif version_lt "$(ollama_version)" "$MIN_OLLAMA"; then
    echo -e "${YELLOW}Ollama $(ollama_version) đã cũ, đang cập nhật...${NC}"
    install_ollama || echo -e "${RED}⚠ Cập nhật lỗi, một số model mới có thể không chạy.${NC}"
fi
command -v ollama &> /dev/null || die "Ollama bị hỏng, hãy chạy lại script."
echo -e "${GREEN}✔ Ollama $(ollama_version)${NC}"

# 3. Tắt toàn bộ tiến trình cũ (KHÔNG xóa model hay phần mềm), rồi chạy mới
stop_old() {
    local pidfile="/tmp/thyocloud.pid" old
    # Menu cũ còn mở ở cửa sổ khác
    old=$(cat "$pidfile" 2>/dev/null)
    if [ -n "$old" ] && [ "$old" != "$$" ] && grep -qa '\.sh' "/proc/$old/cmdline" 2>/dev/null; then
        kill "$old" 2>/dev/null
    fi
    echo "$$" > "$pidfile" 2>/dev/null

    $SUDO systemctl stop ollama 2>/dev/null
    $SUDO pkill -x ollama 2>/dev/null
    $SUDO pkill -f 'lib/[o]llama' 2>/dev/null
    $SUDO pkill -f "[c]loudflared tunnel --url http://localhost:${PORT}" 2>/dev/null
    sleep 2
    # Tiến trình nào còn treo thì buộc tắt
    $SUDO pkill -9 -x ollama 2>/dev/null
    $SUDO pkill -9 -f 'lib/[o]llama' 2>/dev/null
    $SUDO pkill -9 -f "[c]loudflared tunnel --url http://localhost:${PORT}" 2>/dev/null
    rm -f /tmp/ollama.log /tmp/tunnel.log 2>/dev/null
}

echo -e "${YELLOW}Đang tắt phiên cũ...${NC}"
stop_old

export OLLAMA_HOST="127.0.0.1:${PORT}"
# Tiết kiệm RAM cho máy ~7GB (tăng lên 8192 nếu còn dư RAM)
export OLLAMA_CONTEXT_LENGTH="${OLLAMA_CONTEXT_LENGTH:-16384}"
export OLLAMA_MAX_LOADED_MODELS=1
export OLLAMA_NUM_PARALLEL=1

nohup ollama serve > /tmp/ollama.log 2>&1 &

ready=0
for _ in {1..30}; do
    curl -fs "http://127.0.0.1:${PORT}/api/version" >/dev/null 2>&1 && { ready=1; break; }
    sleep 1
done
[ "$ready" -eq 1 ] || die "Ollama không khởi động được. Xem: cat /tmp/ollama.log"

TUNNEL_URL=""
if command -v cloudflared &> /dev/null; then
    nohup cloudflared tunnel --url "http://localhost:${PORT}" \
        --http-host-header="localhost:${PORT}" > /tmp/tunnel.log 2>&1 &
    for _ in {1..30}; do
        TUNNEL_URL=$(grep -o 'https://[-0-9a-z]*\.trycloudflare\.com' /tmp/tunnel.log 2>/dev/null | grep -v '//api\.' | head -n 1)
        [ -n "$TUNNEL_URL" ] && break
        sleep 1
    done
fi

echo -e "\n${YELLOW}[3/3] Sẵn sàng! Link API kết nối Agent / VS Code từ xa:${NC}"
echo -e "${GREEN}👉 ${TUNNEL_URL:-Chưa có link (xem: cat /tmp/tunnel.log)}${NC}"
if [ -z "$TUNNEL_URL" ]; then
    echo -e "${RED}Lý do (10 dòng cuối của log):${NC}"
    tail -n 10 /tmp/tunnel.log 2>/dev/null || echo "Chưa cài được cloudflared."
fi
echo -e "${RED}⚠ Link không có mật khẩu, KHÔNG chia sẻ cho người khác.${NC}"

# Danh sách model (vị trí trong mảng = số trong menu)
MODELS=( ""
    qwen2.5-coder:1.5b qwen2.5-coder:3b qwen2.5-coder:7b deepseek-coder:1.3b
    deepseek-coder:6.7b codegemma:2b starcoder2:3b codellama:7b
    deepseek-r1:1.5b deepseek-r1:7b deepseek-r1:8b
    qwen2.5:1.5b qwen2.5:3b qwen2.5:7b llama3.2:1b llama3.2:3b
    gemma2:2b gemma3:4b phi3.5:3.8b mistral:7b
    qwen3.5:4b qwen3.5:2b gemma4:e2b-it-qat granite4.2:3b lfm3:1.7b qwen3:8b
)
INFO=( ""
    "1.0 GB - Code Roblox siêu nhẹ, tốc độ cao"
    "1.9 GB - Autocomplete Luau, chạy thoải mái"
    "4.7 GB - Code mạnh, máy 7GB nên đóng bớt app"
    "0.8 GB - Sửa lỗi, viết hàm ngắn"
    "3.8 GB - Sửa bug & tối ưu logic"
    "1.6 GB - Gợi ý code nhanh của Google"
    "1.7 GB - Hoàn thiện đoạn mã"
    "3.8 GB - Model lập trình kinh điển của Meta"
    "1.1 GB - Suy luận từng bước, nhẹ"
    "4.7 GB - Thuật toán phức tạp, khá chậm trên CPU"
    "5.2 GB - Sát giới hạn RAM 7GB"
    "1.0 GB - Tiếng Việt & Anh, siêu nhẹ"
    "1.9 GB - Đa năng"
    "4.7 GB - Hiểu ngữ cảnh tốt"
    "1.3 GB - Phản hồi nhanh"
    "2.0 GB - Đa năng cân bằng"
    "1.6 GB - Kịch bản, lời thoại NPC"
    "3.3 GB - Model của Google"
    "2.2 GB - Logic tốt, của Microsoft"
    "4.1 GB - Đa năng, của Pháp"
    "3.4 GB - ⭐ Nên thử đầu tiên cho máy 7GB"
    "2.7 GB - Bản nhẹ, nhanh hơn"
    "4.3 GB - Gemma 4 bản nén tối ưu"
    "2.2 GB - IBM, hỗ trợ gọi tool cho Agent"
    "1.1 GB - Rất nhẹ, hỗ trợ gọi tool"
    "5.2 GB - Sát giới hạn RAM 7GB"
)
TOTAL=$(( ${#MODELS[@]} - 1 ))

show_group() {
    echo -e "${MAGENTA}$1${NC}"
    local i
    for (( i=$2; i<=$3; i++ )); do
        printf " %2d) %-20s %s\n" "$i" "${MODELS[$i]}" "${INFO[$i]}"
    done
}

while true; do
    echo -e "\n${CYAN}==================== DANH SÁCH ${TOTAL} MODEL AI ====================${NC}"
    show_group "[NHÓM 1: CODE ROBLOX (LUAU) & SCRIPT]" 1 8
    show_group "[NHÓM 2: SUY LUẬN LOGIC]" 9 11
    show_group "[NHÓM 3: ĐA NĂNG, Ý TƯỞNG GAME & CỐT TRUYỆN]" 12 20
    show_group "[NHÓM 4: MODEL MỚI CHO MÁY ~7GB RAM]" 21 26
    echo -e "${YELLOW}[TIỆN ÍCH]${NC}  L) Xem model đã tải  D) Xóa model  0) Thoát (API vẫn chạy)"
    echo -e "${CYAN}===============================================================${NC}"

    read -r -p $'👉 Nhập số (VD: 21 hoặc nhiều số: 2 21 24): ' input || break
    read -r -a choices <<< "$input"
    [ "${#choices[@]}" -eq 0 ] && continue

    case "${choices[0]}" in
        0) break ;;
        L|l)
            ollama list
            df -h / | awk 'NR==2{printf "Ổ cứng trống: %s / %s\n", $4, $2}'
            continue ;;
        D|d)
            ollama list
            read -r -p "Tên model muốn xóa (Enter để hủy): " del_name || break
            [ -n "$del_name" ] && ollama rm "$del_name"
            continue ;;
    esac

    selected=()
    for idx in "${choices[@]}"; do
        if [[ "$idx" =~ ^[0-9]{1,3}$ ]] && (( 10#$idx >= 1 && 10#$idx <= TOTAL )); then
            selected+=("${MODELS[$((10#$idx))]}")
        else
            echo -e "${RED}❌ Bỏ qua lựa chọn không hợp lệ: $idx${NC}"
        fi
    done

    if [ "${#selected[@]}" -eq 1 ] && [ "${#choices[@]}" -eq 1 ]; then
        echo -e "\n${GREEN}🚀 Đang tải và chạy [${selected[0]}]... (Gõ /bye để về menu)${NC}"
        ollama run "${selected[0]}" || echo -e "${RED}❌ Không chạy được. Xem: cat /tmp/ollama.log${NC}"
    elif [ "${#selected[@]}" -gt 0 ]; then
        failed=()
        for model in "${selected[@]}"; do
            echo -e "\n${YELLOW}📥 Đang tải [$model]...${NC}"
            ollama pull "$model" || failed+=("$model")
        done
        if [ "${#failed[@]}" -eq 0 ]; then
            echo -e "\n${GREEN}✔ Đã tải xong! Chọn 1 số để chat.${NC}"
        else
            echo -e "\n${RED}❌ Tải lỗi: ${failed[*]}${NC}"
        fi
    fi
done

echo -e "\n${GREEN}Đã thoát menu. API vẫn chạy tại: ${TUNNEL_URL:-http://127.0.0.1:${PORT}}${NC}"
