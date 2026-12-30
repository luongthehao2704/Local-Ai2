#!/bin/bash

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
NC='\033[0m'

clear
echo -e "${CYAN}================================================================${NC}"
echo -e "${GREEN}     🤖 THYOCLOUD AI LAB - KHO 20 MODEL ĐA THỂ LOẠI (2026)      ${NC}"
echo -e "${CYAN}================================================================${NC}"

# 1. Kiểm tra nhanh RAM & Ổ cứng
echo -e "${YELLOW}[1/3] Kiểm tra phần cứng phiên hiện tại...${NC}"
echo -e "CPU: $(nproc) vCPU | RAM trống: $(free -h | awk 'NR==2{print $7}') / $(free -h | awk 'NR==2{print $2}') | Ổ cứng trống: $(df -h / | awk 'NR==2{print $4}')"

# 2. Cài công cụ cần thiết & Ollama
echo -e "\n${YELLOW}[2/3] Cài đặt công cụ nền tảng & Ollama...${NC}"
sudo apt-get update -qq && sudo apt-get install -y -qq curl zstd git tmux jq

if ! command -v cloudflared &> /dev/null; then
    curl -L --output cloudflared.deb https://github.com -s
    sudo dpkg -i cloudflared.deb > /dev/null 2>&1 && rm -f cloudflared.deb
fi

if ! command -v ollama &> /dev/null; then
    curl -fsSL https://ollama.com | sh
fi

# 3. Khởi chạy Ollama API + Cloudflared Tunnel chạy ngầm
sudo systemctl stop ollama 2>/dev/null || true
pkill -f "ollama serve" 2>/dev/null || true
export OLLAMA_HOST=0.0.0.0:11434
export OLLAMA_ORIGINS="*"
nohup ollama serve > /tmp/ollama.log 2>&1 &
sleep 3

pkill -f "cloudflared tunnel" 2>/dev/null || true
nohup cloudflared tunnel --url http://localhost:11434 > /tmp/tunnel.log 2>&1 &
sleep 5
TUNNEL_URL=$(grep -o 'https://[-0-9a-z]*\.trycloudflare\.com' /tmp/tunnel.log | head -n 1)

echo -e "\n${YELLOW}[3/3] Sẵn sàng! Link API kết nối Agent / VS Code từ xa:${NC}"
echo -e "${GREEN}👉 ${TUNNEL_URL:-Đang khởi tạo... (gõ 'cat /tmp/tunnel.log' để xem)}${NC}"

#!/bin/bash

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
MAGENTA='\033[0;35m'
RED='\033[0;31m'
NC='\033[0m'

clear
echo -e "${CYAN}================================================================${NC}"
echo -e "${GREEN}     🤖 THYOCLOUD AI LAB - KHO 20 MODEL ĐA THỂ LOẠI (2026)      ${NC}"
echo -e "${CYAN}================================================================${NC}"

# 1. Kiểm tra nhanh RAM & Ổ cứng
echo -e "${YELLOW}[1/3] Kiểm tra phần cứng phiên hiện tại...${NC}"
echo -e "CPU: $(nproc) vCPU | RAM trống: $(free -h | awk 'NR==2{print $7}') / $(free -h | awk 'NR==2{print $2}') | Ổ cứng trống: $(df -h / | awk 'NR==2{print $4}')"

# 2. Cài công cụ cần thiết, Cloudflared & Ollama
echo -e "\n${YELLOW}[2/3] Cài đặt công cụ nền tảng, Cloudflared & Ollama...${NC}"
sudo apt-get update -qq && sudo apt-get install -y -qq curl zstd git tmux jq

if ! command -v cloudflared &> /dev/null; then
    sudo mkdir -p --mode=0755 /usr/share/keyrings
    curl -fsSL https://cloudflare.com | sudo tee /usr/share/keyrings/cloudflare-public-v2.gpg >/dev/null
    echo 'deb [signed-by=/usr/share/keyrings/cloudflare-public-v2.gpg] https://cloudflare.com any main' | sudo tee /etc/apt/sources.list.d/cloudflared.list >/dev/null
    sudo apt-get update -qq && sudo apt-get install -y -qq cloudflared
fi

if ! command -v ollama &> /dev/null; then
    curl -fsSL https://ollama.com | sh
fi

# 3. Khởi chạy Ollama API + Cloudflared Tunnel chạy ngầm
sudo systemctl stop ollama 2>/dev/null || true
pkill -f "ollama serve" 2>/dev/null || true
export OLLAMA_HOST=0.0.0.0:11434
export OLLAMA_ORIGINS="*"
nohup ollama serve > /tmp/ollama.log 2>&1 &
sleep 3

pkill -f "cloudflared tunnel" 2>/dev/null || true
nohup cloudflared tunnel --url http://localhost:11434 > /tmp/tunnel.log 2>&1 &
sleep 5
TUNNEL_URL=$(grep -o 'https://[-0-9a-z]*\.trycloudflare\.com' /tmp/tunnel.log | head -n 1)

echo -e "\n${YELLOW}[3/3] Sẵn sàng! Link API kết nối Agent / VS Code từ xa:${NC}"
echo -e "${GREEN}👉 ${TUNNEL_URL:-Đang khởi tạo... (gõ 'cat /tmp/tunnel.log' để xem)}${NC}"

# Danh sách 20 Model
MODELS=(
    "" # index 0 bỏ trống
    "qwen2.5-coder:1.5b"
    "qwen2.5-coder:3b"
    "qwen2.5-coder:7b"
    "deepseek-coder:1.3b"
    "deepseek-coder:6.7b"
    "codegemma:2b"
    "starcoder2:3b"
    "codellama:7b"
    "deepseek-r1:1.5b"
    "deepseek-r1:7b"
    "deepseek-r1:8b"
    "qwen2.5:1.5b"
    "qwen2.5:3b"
    "qwen2.5:7b"
    "llama3.2:1b"
    "llama3.2:3b"
    "gemma2:2b"
    "gemma3:4b"
    "phi3.5:3.8b"
    "mistral:7b"
)

while true; do
    echo -e "\n${CYAN}==================== DANH SÁCH 20 MODEL AI ====================${NC}"
    echo -e "${MAGENTA}[NHÓM 1: CHUYÊN CODE ROBLOX (LUAU) & SCRIPT]${NC}"
    echo "  1) qwen2.5-coder:1.5b   (1.0 GB) - Code Roblox siêu nhẹ, tốc độ cao"
    echo "  2) qwen2.5-coder:3b     (1.9 GB) - Chuẩn nhất cho máy 8GB RAM"
    echo "  3) qwen2.5-coder:7b     (4.7 GB) - Code thông minh nhất (Cần 12-16GB RAM)"
    echo "  4) deepseek-coder:1.3b  (0.8 GB) - Nhẹ nhất, chuyên sửa lỗi/viết hàm ngắn"
    echo "  5) deepseek-coder:6.7b  (3.8 GB) - Sửa bug & tối ưu logic game cực tốt"
    echo "  6) codegemma:2b         (1.6 GB) - Gợi ý code tốc độ cao của Google"
    echo "  7) starcoder2:3b        (1.7 GB) - Chuyên hoàn thiện đoạn mã (Autocomplete)"
    echo "  8) codellama:7b         (3.8 GB) - Model lập trình kinh điển của Meta"

    echo -e "${MAGENTA}[NHÓM 2: SUY LUẬN LOGIC SÂU (REASONING / THINKING)]${NC}"
    echo "  9) deepseek-r1:1.5b     (1.1 GB) - Tự suy nghĩ từng bước trước khi trả lời"
    echo " 10) deepseek-r1:7b       (4.7 GB) - Thiết kế hệ thống & thuật toán phức tạp"
    echo " 11) deepseek-r1:8b       (4.9 GB) - Suy luận sâu bản Llama (Cần 16GB RAM)"

    echo -e "${MAGENTA}[NHÓM 3: ĐA NĂNG, LÊN Ý TƯỞNG GAME & CỐT TRUYỆN]${NC}"
    echo " 12) qwen2.5:1.5b         (1.0 GB) - Hỗ trợ tiếng Việt & tiếng Anh siêu nhẹ"
    echo " 13) qwen2.5:3b           (1.9 GB) - Toàn diện, thông minh, cân mọi tác vụ"
    echo " 14) qwen2.5:7b           (4.7 GB) - Hiểu ngữ cảnh dài cực tốt (Cần 16GB RAM)"
    echo " 15) llama3.2:1b          (1.3 GB) - Phản hồi gần như ngay lập tức"
    echo " 16) llama3.2:3b          (2.0 GB) - Đa năng cân bằng tốt nhất của Meta"
    echo " 17) gemma2:2b            (1.6 GB) - Viết kịch bản, lời thoại NPC mượt"
    echo " 18) gemma3:4b            (3.3 GB) - Thế hệ mới của Google, hiểu sâu"
    echo " 19) phi3.5:3.8b          (2.2 GB) - Model của Microsoft, logic sắc bén"
    echo " 20) mistral:7b           (4.1 GB) - Model huyền thoại đa năng của Pháp"

    echo -e "${YELLOW}[TIỆN ÍCH QUẢN LÝ]${NC}"
    echo "  L) Xem các model đã tải & dung lượng ổ cứng còn lại"
    echo "  D) Xóa bớt model để giải phóng ổ cứng"
    echo "  0) Thoát menu (API vẫn chạy ngầm)"
    echo -e "${CYAN}===============================================================${NC}"

    read -p $'👉 Nhập số để cài & chạy (VD: 2 hoặc nhập nhiều số: 1 4 9): ' input

    if [[ "$input" == "0" ]]; then
        echo -e "${GREEN}Đã thoát menu. API Tunnel vẫn chạy tại: $TUNNEL_URL${NC}"
        break
    elif [[ "$input" == "L" || "$input" == "l" ]]; then
        echo -e "\n${YELLOW}--- Danh sách model đang lưu trên máy ---${NC}"
        ollama list
        df -h / | awk 'NR==2{printf "Ổ cứng trống: %s / %s\n", $4, $2}'
        continue
    elif [[ "$input" == "D" || "$input" == "d" ]]; then
        ollama list
        read -p "Nhập tên model muốn xóa (VD: qwen2.5-coder:3b): " del_name
        ollama rm "$del_name"
        continue
    fi

    # Xử lý khi chọn 1 hoặc nhiều số cùng lúc
    choices=($input)
    count=${#choices[@]}

    if [ "$count" -eq 1 ]; then
        idx=${choices[0]}
        if [[ "$idx" =~ ^[0-9]+$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le 20 ]; then
            selected=${MODELS[$idx]}
            echo -e "\n${GREEN}🚀 Đang tải và khởi chạy [$selected]... (Gõ /bye để thoát chat về menu)${NC}"
            ollama run "$selected"
        else
            echo -e "${RED}❌ Số không hợp lệ!${NC}"
        fi
    else
        # Nếu nhập nhiều số cùng lúc -> Tải hàng loạt trước
        for idx in "${choices[@]}"; do
            if [[ "$idx" =~ ^[0-9]+$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le 20 ]; then
                selected=${MODELS[$idx]}
                echo -e "\n${YELLOW}📥 Đang tải về [$selected]...${NC}"
                ollama pull "$selected"
            else
                echo -e "${RED}❌ Bỏ qua số không hợp lệ: $idx${NC}"
            fi
        done
        echo -e "\n${GREEN}✔ Đã tải xong tất cả model bạn chọn! Gõ 'L' để kiểm tra hoặc chọn 1 số để chat ngay.${NC}"
    fi
done
 ✔ Đã tải xong tất cả model bạn chọn! Gõ 'L' để kiểm tra hoặc chọn 1 số để chat ngay.${NC}"
    fi
done
