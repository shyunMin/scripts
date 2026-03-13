#!/bin/bash

# 0. 저장할 폴더 설정 및 생성 (없으면 생성)
SAVE_DIR="$HOME/Pictures/Screenshots"
mkdir -p "$SAVE_DIR"

echo "=== Tizen Screenshot Tool ==="

# 1. 연결된 타이젠 디바이스 배열(Array)로 가져오기
# 'device' 상태인 기기들의 ID만 추출해서 띄어쓰기 기준으로 배열에 저장합니다.
DEVICES=($(sdb devices | grep -v "List of devices attached" | grep -w "device" | awk '{print $1}'))
NUM_DEVICES=${#DEVICES[@]}

# 2. 기기 개수에 따른 분기 처리 및 선택
if [ "$NUM_DEVICES" -eq 0 ]; then
    echo "❌ 에러: 연결된 타이젠 디바이스를 찾을 수 없습니다."
    exit 1
elif [ "$NUM_DEVICES" -eq 1 ]; then
    # 기기가 1대뿐이면 묻지 않고 바로 선택
    DEVICE_ID="${DEVICES[0]}"
    echo "✅ 단일 디바이스 연결됨. 자동 선택: $DEVICE_ID"
else
    # 기기가 2대 이상이면 선택 메뉴 출력
    echo "✅ $NUM_DEVICES 대의 디바이스가 연결되어 있습니다."
    echo "캡처할 디바이스의 번호를 선택하세요:"
    
    # 프롬프트 모양 설정
    PS3="번호 입력 (1-$NUM_DEVICES): " 
    
    # select 문으로 터미널 UI 메뉴 생성
    select SELECTED in "${DEVICES[@]}"; do
        if [ -n "$SELECTED" ]; then
            DEVICE_ID=$SELECTED
            echo "👉 선택된 디바이스: $DEVICE_ID"
            break
        else
            echo "❌ 잘못된 입력입니다. 목록에 있는 번호를 입력해주세요."
        fi
    done
fi

# 3. 타이젠 디바이스 root 연결
echo "🔑 Root 권한 획득 중..."
sdb -s "$DEVICE_ID" root on

# root on 이후 SDB 데몬이 재시작될 수 있으므로 아주 잠깐 대기
sleep 1 

# 4. 스크린샷 명령 실행 (유니크한 파일명 생성)
CURRENT_TIME=$(date +"%Y%m%d_%H%M%S")
FILENAME="tizen_screenshot_${CURRENT_TIME}.png"

echo "📸 스크린샷 촬영 중... ($FILENAME)"
sdb -s "$DEVICE_ID" shell "enlightenment_info -dump_screen winfo -p /tmp/ -n $FILENAME"

# 5. 스크린샷 PC로 가져오기
echo "📥 PC로 파일 가져오는 중..."
sdb -s "$DEVICE_ID" pull "/tmp/$FILENAME" "$SAVE_DIR/"

# 결과 확인
if [ -f "$SAVE_DIR/$FILENAME" ]; then
    echo "🎉 스크린샷 저장 성공!"
    echo "저장 위치: $SAVE_DIR/$FILENAME"
    
    # 디바이스에 남은 임시 캡처 파일 삭제 (디바이스 용량 확보)
    sdb -s "$DEVICE_ID" shell "rm /tmp/$FILENAME"
else
    echo "❌ 에러: 스크린샷 파일을 가져오지 못했습니다."
fi