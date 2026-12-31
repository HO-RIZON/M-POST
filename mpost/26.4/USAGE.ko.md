# M-POST 사용 설명서

M-POST is an unofficial project. It is not approved by or associated with Mojang or Microsoft.

설치용 ZIP은 압축을 풀지 않고 아래 절차에 따라 적용합니다. 소스에서 직접 빌드하는 경우에만 Python 3.10 이상과 Pillow를 준비하고 저장소 루트에서 다음 명령을 실행하세요.

```sh
python3 mpost/26.4/build_runtime.py
python3 mpost/26.4/examples/vitals/build_vitals.py
```

[English](USAGE.en.md) · [전체 시험 명령과 상태 표시](README.md)

[체력·허기 예제 바로 시작](#vitals) · [문제 해결](#support)

## 실행 사양과 기술적 한계

이 안내서는 파일명이 `-26.4.zip`으로 끝나는 팩용입니다. **Runtime과 Commands는 같은 버전**을 설치하세요. Vitals를 사용할 때도 세 파일 모두 같은 버전이 필요합니다. 26.3을 사용한다면 [26.3 설치 파일](https://github.com/HO-RIZON/M-POST/releases/tag/v0.1.0-alpha.1)을 선택하세요.

제작·배포 및 지원 · RA-IDER (GitHub: HO-RIZON)

문의 이메일 · [hurb.project.contact@gmail.com](mailto:hurb.project.contact@gmail.com) · Discord `@ra_ider`

| 항목 | 사용 조건 |
|---|---|
| 게임 | Minecraft Java Edition 26.4, 명령어를 사용할 수 있는 싱글플레이 월드 |
| 기본 팩 | 같은 배포 버전의 Runtime 리소스팩과 Commands 데이터팩. 각각 팩 형식 104.0과 129.0을 사용합니다. |
| 렌더링 | 기본 텍스트 정점 셰이더를 M-POST 버전으로 교체하고 포스트 이펙트를 실행할 수 있어야 합니다. |
| 화면 크기 | 구석 Display 입력과 통신 버스를 함께 쓸 때 내부 렌더 타깃은 가로 158픽셀 이상, 세로 235픽셀 이상이어야 합니다. 이 값은 코드상 크기 검사 기준입니다. |
| 설치 도구 | 배포 ZIP은 바닐라 클라이언트에서 바로 사용합니다. 모드·플러그인·Python 설치가 필요 없습니다. 소스 빌드에는 Python 3.10 이상과 Pillow를 사용합니다. |

**확인한 환경**은 Minecraft Java 26.4.1, macOS, Apple M1입니다. 26.4 최초 릴리즈와 다른 패치 버전은 미검증입니다. CPU·GPU·메모리의 최소 사양은 별도로 측정하지 않았습니다. Windows·Linux, 다른 GPU 및 장시간 고부하 환경에서의 동작은 미검증입니다.

- 현재 지원 범위는 싱글플레이입니다. 화면 상단에 통신 픽셀이 보일 수 있습니다.
- 다른 팩이 `minecraft:end_of_frame` 또는 `minecraft:core/text`를 덮어쓰면 수신이나 화면 복구가 중단될 수 있습니다. Vitals 예제는 같은 버전의 Health와 Hunger를 Runtime보다 위에 두세요.
- CMD에서 GLSL로만 전송합니다. ACK는 GPU 내부에서 처리하므로 명령어에서 수신 성공을 조회할 수 없습니다.
- 틱과 렌더 프레임의 속도 차이, 일시정지 또는 프레임 저하로 중간 값이 누락될 수 있습니다. 중요한 상태는 CMD에 유지하고 복귀 시 최신 값을 다시 보내세요.

## 설치 및 실행

Minecraft Java 26.4의 명령을 사용할 수 있는 싱글플레이 테스트 월드를 엽니다. `M-POST-Runtime-Candidate-26.4.zip`을 클라이언트 `resourcepacks/`에 넣고 활성화합니다. 이전 EOF·AB 실험 팩은 끕니다. `M-POST-Commands-26.4.zip`은 월드의 `datapacks/`에 넣습니다.

채팅에서 `/reload` 후 `/function mpost:start_multichannel_short`를 실행합니다. 청록색은 수신 사본의 체크섬 일치와 GPU 내부 ACK, 주황색은 대기 또는 진행 중, 빨간색은 거절·만료·체크섬 오류입니다. 시험을 마치면 `/function mpost:stop`을 실행합니다.

## 내 데이터팩에서 .mcfunction 작성하기

1. 데이터팩 루트에 `pack.mcmeta`를 둡니다. 26.4용 형식은 [동봉 데이터팩의 pack.mcmeta](commands/pack.mcmeta)를 참고하세요.
2. UTF-8 텍스트 파일 `data/mygame/function/start_mpost.mcfunction`을 만듭니다.
3. 명령은 줄마다 하나씩 쓰고 맨 앞의 슬래시는 뺍니다. 시작 함수는 시험 Display를 만들고 플레이어에게 포스트 이펙트를 등록하므로 플레이어를 실행 주체로 지정합니다.

```mcfunction
# 싱글플레이의 플레이어에게 시험 흐름을 등록합니다.
execute as @p at @s run function mpost:start_multichannel_short
```

`/reload` 후 채팅에서 `/function mygame:start_mpost`를 실행합니다. 중지용 파일 `data/mygame/function/stop_mpost.mcfunction`에는 `execute as @p at @s run function mpost:stop`을 넣습니다. 시작 함수는 한 번 호출하세요. 매 틱 호출하면 시험 상태가 다시 설정됩니다.

## 송신 내용을 바꾸려면

[기존 짧은 패킷 갱신 함수](commands/data/mpost/function/corner/state_next.mcfunction)는 채널 17의 Register 0/A Display를 갱신하는 예제입니다. 저장소에 텍스트 컴포넌트를 구성하고, M-POST 전용 글리프와 앞색·그림자 색으로 인코딩한 다음 Display의 `text`에 복사합니다. 장면과 패킷 배치를 바꾸려면 [시험 데이터 생성기](build_corner.py)와 [밀집 패킷 생성기](build_dense.py)를 함께 참고하세요. 색상 몇 개만 임의로 바꾸면 헤더나 체크섬이 맞지 않을 수 있습니다.

이 프리릴리즈의 함수는 시험 프로필입니다. 임의 값을 보내는 범용 `mpost:send` 함수는 제공되지 않습니다. ACK는 GPU 내부 상태이며 CMD 함수의 반환값으로 읽을 수 없습니다.

## GLSL에서 받은 데이터 읽기

[수신 효과](runtime/assets/mpost/post_effect/receiver.json)의 `consume` 패스는 CMD에서 구석 픽셀로 들어온 패킷이 M-POST 버스에서 전송될 때 데이터를 `consumed`로 복사합니다. 다음 blit 패스가 이를 영속 타깃 `inbox`에 기록합니다. 그 뒤 [participant 셰이더](runtime/assets/mpost/shaders/post/participant.fsh)에서 JSON의 `sampler_name: "Receipt"`가 GLSL의 `uniform sampler2D ReceiptSampler;`에 연결됩니다.

기존 `participant.fsh`를 바탕으로, 수신자 분기가 최종 전송 창의 세션·송신자·전송 번호·인덱스를 대조해 ACK를 작성하는 지점에서 다음과 같이 첫 4바이트를 읽을 수 있습니다.

```glsl
int word = 0; // 4바이트 단위 인덱스. 짧은 시험 패킷의 첫 워드
ivec2 pos = ivec2(word % 256, tx * 257 + word / 256);
uvec4 payload = at(ReceiptSampler, pos); // R, G, B, A 순서의 바이트
```

`tx`는 수신자가 확인한 송신 슬롯이며 채널 번호 17이나 18을 그대로 넣는 값이 아닙니다. `at()`은 [protocol.glsl](runtime/assets/mpost/shaders/include/protocol.glsl)의 RGBA8 읽기 헬퍼입니다. 여러 워드를 읽을 때는 실제 패킷 길이 안에서만 접근하고, 완료 상태와 체크섬을 확인한 뒤 게임의 셰이더 상태에 반영하세요. 소비용 패스를 추가할 때는 `inbox`를 입력으로 바인딩하고 출력은 별도 타깃으로 지정합니다. 같은 타깃을 한 패스에서 읽고 쓰지 않습니다. ACK와 수신 바이트는 GLSL에서 사용합니다.

## 작동 원리와 패킷 구조

CMD는 전용 글리프를 담은 text_display를 갱신합니다. 코어 정점 셰이더가 표시 위치를 슬롯별 화면 구석으로 옮깁니다. 수신 패스는 기준점으로 픽셀을 찾아 색을 바이트로 복원합니다. [decode](runtime/assets/mpost/shaders/post/decode.fsh)와 [latch](runtime/assets/mpost/shaders/post/latch.fsh)가 검사한 값을 송신 패스가 GPU 버스로 보냅니다. 다음은 **짧은 패킷**의 논리 필드입니다. 밀집 프로필에는 이 배치를 적용하지 마세요.

| RGB 필드 | 의미 |
|---|---|
| id | 채널 17 또는 18, 0, 레지스터 0 또는 1. A/B는 별도 Display 슬롯 |
| text, shade | 각각 3바이트. 디코딩 후 각 워드의 A는 255 |
| seq | 0, 순번 상위, 순번 하위. 1부터 증가. 같은 세션에서 0으로 순환 금지 |
| check | `text ^ shade.gbr ^ seq ^ id ^ uvec3(101,81,45)` |

버스 내부는 **하위 바이트 우선**입니다. 예를 들어 순번 258은 화면 RGB에서 (0,1,2), 버스의 전송 ID에서는 (2,1)입니다. 표시 갱신과 프레임은 비동기라 중간값을 건너뛸 수 있습니다. ESC 복귀 시 최신 상태를 다시 보내세요.

## GLSL끼리 공용 RAM으로 송수신하기

먼저 채팅에서 `/function mpost:start`로 [GLSL 전용 초기화](commands/data/mpost/function/start.mcfunction)를 시험하세요. 등록 순서는 begin 또는 begin_alt → sender → receiver → status → seal → minecraft:end_of_frame입니다. begin은 버스를 열고 seal은 닫습니다. EOF는 프레임 경계에서 전송 상태를 처리합니다. 별도 효과끼리는 main의 예약 영역을 통해 통신합니다. 영속 RAM과 inbox는 각각 소유한 효과 내부에서만 접근합니다.

[송신과 수신의 전체 코드](runtime/assets/mpost/shaders/post/participant.fsh)에서 role 0은 송신, 1은 수신입니다. 먼저 원본 픽셀을 복사하고 OPEN과 세션, 등록된 PID를 확인합니다. 송신 슬롯의 상태가 비어 있을 때 ALLOC, WRITING일 때 PUT을 **서로 다른 프레임**에 기록합니다. 아래는 기존 분기 안에서 쓰는 1워드 예입니다.

```glsl
if (role == 0 && desc.r == 0u) {
    a = uvec4(ALLOC, 0, rx, 0);
    b = uvec4(1, 0, 0, 0); // ID 1, length - 1 = 0
} else if (role == 0 && desc.r == uint(WRITING) && pair16(id.rg) == 1) {
    a = uvec4(PUT, 0, 0, 0);
    b = uvec4(1, 0, 0, 0); // ID 1, offset 0
    body = uvec4(0, 127, 128, 255);
}
```

`slot(pid)+5…8`에 a, b, body, stamp(a,b,body)를 각각 해당 픽셀의 출력으로 기록합니다. EOF가 요청을 검사하고 `ramXY(bank,address)`로 매핑한 RAM에서 수신 창으로 전달합니다. 창 하나는 최대 128워드입니다. READY가 되면 [consume](runtime/assets/mpost/shaders/post/consume.fsh)이 창을 inbox로 복사합니다. 메타데이터 행 `tx*257+256`의 x=0은 ID와 시작 인덱스, x=1은 세션·송신 슬롯·유효 표시·워드 수−1, x=2는 누적 해시입니다. 수신자는 일치하는 창에 ACK를 보냅니다. 위의 ReceiptSampler 예제로 읽으세요. 시험값은 송신 측 TEST_WORD에서 변경합니다. 수신자가 누적 해시를 대조합니다.

## 메모리 읽기와 재사용 가능한 수신 모듈

### Public RAM과 Private RAM

여기서 Public RAM은 M-POST의 Shared RAM입니다. Hurb 언어의 PR과는 별도입니다. 런타임의 물리 `ram` 타깃은 EOF 그래프가 소유합니다. 해당 그래프 내부에서만 `{"sampler_name":"Ram","target":"ram"}`으로 바인딩하세요. 유효한 전송의 descriptor.g는 bank, extent.rg는 시작 주소, extent.ba는 워드 수−1입니다. 주소는 소유권과 길이를 검증한 후 읽습니다. 독립 효과는 아래 수신 모듈로 전달된 사본을 읽습니다.

Private RAM을 만들려면 자신의 JSON에 고정 크기 `"private_state":{"width":16,"height":1,"persistent":true}`를 선언하고 샘플러 `Private`에 연결합니다. 아래 예제는 픽셀 하나가 RGBA8 4바이트일 때 쓰는 코드입니다. 쓰기 패스는 다른 타깃에 출력하고 다음 패스에서 `private_state`로 복사하세요.

```glsl
// Include <mpost:protocol.glsl> in the enclosing shader.
uniform sampler2D RamSampler;
uniform sampler2D PrivateSampler;

uvec4 readSharedWord(int bank, int address) {
    return at(RamSampler, ramXY(bank, address));
}

uvec4 readPrivateWord(ivec2 pixel) {
    return at(PrivateSampler, pixel);
}
```

### GLSL → GLSL 및 CMD → GLSL 수신 모듈

아래 GLSL을 `protocol.glsl`을 포함한 셰이더에 붙여 쓰세요. [receiver.json](runtime/assets/mpost/post_effect/receiver.json)의 `consumed → inbox` 복사 직후, 같은 그래프에 소비 패스를 추가합니다. 입력은 `Scene → minecraft:main`, `Receipt → inbox`로 연결하고 별도 타깃에 출력합니다. 기존 participant의 ACK 패스도 유지하세요. 모듈은 세션, PID, 전송 번호, 최종 창, 누적 해시가 일치할 때만 원하는 워드를 반환합니다. 애플리케이션 상태에 한 번만 반영하려면 세션·송신 키·순번을 사용해 중복을 제거하세요.

```glsl
uniform sampler2D SceneSampler;
uniform sampler2D ReceiptSampler;

bool receiveWord(uint senderKey, int word, out uvec4 payload) {
    payload = uvec4(0);
    if (!fits(SceneSampler) || row(SceneSampler, 0) != OPEN || word < 0)
        return false;

    uint session = row(SceneSampler, slot(0) + 11).r;
    int tx = -1;
    int rx = -1;
    for (int pid = 0; pid < PEERS; ++pid) {
        uvec4 owner = row(SceneSampler, slot(pid) + 10);
        if (owner == uvec4(senderKey, session, 0, 0)) tx = pid;
        if (owner == uvec4(2u, session, 0, 0)) rx = pid;
    }
    if (tx < 0 || rx < 0) return false;

    int base = slot(tx);
    uvec4 descriptor = row(SceneSampler, base);
    if (descriptor.r != uint(READY) || descriptor.b != uint(rx)) return false;
    int count = pair16(row(SceneSampler, base + 2).ba) + 1;
    int offset = pair16(row(SceneSampler, base + 3).ba);
    if (offset >= count || word >= count) return false;

    int metaY = tx * 257 + 256;
    uvec2 serial = row(SceneSampler, base + 1).rg;
    uvec4 tag = at(ReceiptSampler, ivec2(1, metaY));
    if (all(equal(serial, uvec2(0))) ||
        at(ReceiptSampler, ivec2(0, metaY)) != uvec4(serial, bytes16(offset)) ||
        tag != uvec4(session, uint(tx), 1u, uint(count - offset - 1)) ||
        count - offset > WINDOW_WORDS ||
        at(ReceiptSampler, ivec2(2, metaY)) != row(SceneSampler, base + 13))
        return false;

    payload = at(ReceiptSampler, ivec2(word % 256, tx * 257 + word / 256));
    return true;
}

// GLSL -> GLSL. Stock sender key 1. Repeat for other words as needed.
bool receiveGLSL(int word, out uvec4 payload) {
    return receiveWord(1u, word, payload);
}

// CMD -> GLSL. Use the stable key configured by the selected sender effect.
bool receiveCMD(uint senderKey, int word, out uvec4 payload) {
    payload = uvec4(0);
    return cmdSource(senderKey) && receiveWord(senderKey, word, payload);
}
```

### CMD → GLSL 송신 예제

짧은 시험 패킷은 월드에서 `/function mpost:start_multichannel_short`를 실행한 후 `/function mpost:corner/state_next`로 갱신합니다. 채널 17/A의 슬롯 0 전송 순번 2에서 `receiveCMD(5u, 0, payload)`로 읽으면 앞색 워드는 `uvec4(24,127,255,255)`입니다. 이 함수는 고정 예제이므로 순번 2가 이미 처리됐다면 다시 초기화한 뒤 실행하세요.

실시간 값은 [Vitals 송신 함수](examples/vitals/commands/data/mpost_vitals/function/sample.mcfunction)처럼 점수판에 담고 [인코더](examples/vitals/commands/data/mpost_vitals/function/encode/packet.mcfunction)에서 두 RGB 워드, 순번, 검사색을 만드세요. [매크로](examples/vitals/commands/data/mpost_vitals/function/encode/display.mcfunction)가 슬롯 0의 Display를 갱신합니다. 수신 모듈에서 `receiveCMD(5u, 0, front)`와 `receiveCMD(5u, 1, shadow)`를 같은 호출에 사용하면 아래 실습의 바이트 형식으로 해석할 수 있습니다. 다른 채널에 적용할 때는 sender JSON의 `Layout.y`에서 키를 확인하세요. 일반 데이터도 선택한 레인의 워드 수, 패킷 형식과 체크섬을 따라야 합니다.

<a id="vitals"></a>

## 실습 — 체력과 허기를 독립적인 두 셰이더에 연결하기

Java 26.4 싱글플레이용 예제입니다. 기존 시험을 중지한 후 아래 파일을 압축 해제 없이 설치하세요. 소스 코드 ZIP은 설치 대상에서 제외합니다. 두 효과 모두 사용하려면 총 다섯 파일이 필요합니다.

| 위치 | 파일 | 역할 |
|---|---|---|
| 월드 datapacks/ | M-POST-Commands-26.4.zip | Display 생성 및 정리 |
| 월드 datapacks/ | M-POST-Vitals-Commands-26.4.zip | 플레이어 값 수집·인코딩 및 효과 등록 |
| 클라이언트 resourcepacks/ | M-POST-Runtime-Candidate-26.4.zip | 전송 버스와 디코더 |
| 클라이언트 resourcepacks/ | M-POST-Vitals-Health-26.4.zip | 현재 체력 ÷ 최대 체력이 낮을수록 붉게 표시 |
| 클라이언트 resourcepacks/ | M-POST-Vitals-Hunger-26.4.zip | 허기가 낮을수록 화면이 물결처럼 흔들림 |

리소스팩을 활성화하고 월드에서 아래 두 줄을 차례로 실행합니다. 한 효과만 설치했다면 두 번째 줄의 init을 init_health 또는 init_hunger로 바꾸세요. 종료할 때는 /function mpost_vitals:stop을 먼저 실행하고 팩을 제거하세요.
```mcfunction
/reload
/function mpost_vitals:init
```
### 1. 초기화 함수와 등록 순서

[함수 디렉터리](examples/vitals/commands/data/mpost_vitals/function/)의 init.mcfunction은 가장 가까운 플레이어를 실행 주체로 선택합니다. load 태그가 먼저 점수판을 준비합니다. 자신의 data/mygame/function/init.mcfunction에도 다음 한 줄을 사용할 수 있습니다.
```mcfunction
execute as @p at @s run function mpost_vitals:mode_both
```

모드 선택 함수가 mv_mode를 설정하고 아래 restart.mcfunction을 실행합니다. init은 한 번만 실행하세요. 매 틱 다시 실행하면 세션과 순번이 초기화됩니다. 움직임에 민감하다면 /function mpost_vitals:init_health로 착색만 켤 수 있습니다.

```mcfunction
function mpost_vitals:teardown
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:corner_cmd_sender_slot_0
posteffect add @s mpost:receiver
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
tag @s add mv_active
scoreboard players set @s mv_seq 0
scoreboard players set @s mv_delay 4
function mpost_vitals:sample
```

데이터 처리용 패스는 receiver 뒤, seal 앞에서 버스를 읽을 수 있습니다. 화면 전체를 바꾸는 효과는 EOF의 exchange가 왼쪽 아래 158×73 픽셀을 복원한 뒤에 넣습니다. 복원 전에 색칠하면 구석이 원본으로 덮이고 왜곡이 버스 데이터를 화면 안쪽으로 끌어올 수 있습니다.

### 2. 명령 반환값을 레지스터로 넘기기

sample.mcfunction의 아래 세 줄이 숫자 반환값을 점수판에 저장합니다. @s는 플레이어입니다. success를 쓰면 성공 여부만 저장됩니다.
```mcfunction
execute store result score #health mv_data run data get entity @s Health 100
execute store result score #max mv_data run attribute @s minecraft:max_health get 100
execute store result score #food mv_data run data get entity @s foodLevel
```
tick → update → sample은 정상 동작 중 4틱마다 갱신합니다. 체력과 최대 체력은 100배 정수이며 최대 표현값은 655.35입니다. 최대 체력의 최솟값은 인코딩 단위로 1입니다. 허기는 0~20이고 포화도는 포함하지 않습니다. encode/packet이 바이트와 검사값을 만들고 encode/display 매크로가 storage의 fields를 사용해 슬롯 0을 갱신합니다. 점수판에 쓰기만 해서는 GPU로 전송되지 않습니다.

채널 17, 레지스터 0, A의 예제 전용 배치입니다. 체력 10, 최대 20, 허기 8이면 1000 = 0x03E8, 2000 = 0x07D0이므로 다음과 같습니다.
```glsl
// text = (HP high, HP low, max high, 255) = (3,232,7,255)
// shade = (max low, food, signature, 255) = (208,8,87,255)
float hp = float(text.r * 256u + text.g);
float maximum = float(text.b * 256u + shade.r);
float healthRatio = clamp(hp / max(maximum, 1.0), 0.0, 1.0);
float foodRatio = clamp(float(shade.g) / 20.0, 0.0, 1.0);
```

서명은 84 + 효과 비트 마스크입니다. 체력만 85, 허기만 86, 둘 다 87입니다.

### 3. 두 리소스팩을 분리해서 빌드하기

저장소 루트에서 아래 명령을 실행하세요. Python 빌더는 제작할 때만 필요합니다.

```sh
python3 mpost/26.4/examples/vitals/build_vitals.py
```

[빌더](examples/vitals/build_vitals.py)는 examples/vitals/dist/에 ZIP 세 개를 만듭니다. pack.mcmeta와 assets/ 또는 data/가 ZIP 최상단에 있어야 합니다.

**리소스팩 목록 위에서 아래 순서**로 Health와 Hunger를 Runtime보다 높게 두세요. 두 효과의 상대 순서는 자유입니다. 같은 버전의 두 ZIP은 동일한 minecraft:end_of_frame 정의를 포함하고 서로 다른 효과 파일을 공급합니다. Minecraft는 같은 경로의 JSON을 병합하지 않습니다. 다른 EOF 팩을 함께 쓰려면 빌드 시 하나의 그래프로 합쳐야 합니다. 이전 Runtime과 섞지 마세요.

1. [수신 코드](examples/vitals/shaders/receive.fsh)는 봉인된 main에서 현재 세션의 송신 키 5와 수신 키 2를 찾습니다. READY, 두 워드, ACK 위치와 stamp, 해시를 확인해 수신 값을 보존합니다.
2. exchange가 저장했던 장면을 복구합니다. 이 시점부터는 화면 좌표를 이동해도 버스의 RGBA 값이 장면에 섞이지 않습니다.
3. 복구된 장면에 허기 굴절을 적용하고 그 출력을 체력 착색의 입력으로 사용합니다. 각 패스는 별도 타깃에 씁니다. 마지막 결과를 main으로 복사합니다.

[빌더의 example_eof()](examples/vitals/build_vitals.py)는 기존 EOF 그래프 앞에 수신과 캐시 복사를 추가합니다. 마지막에는 main → vitals_screen → main 순으로 두 효과를 연결합니다. vitals_cache의 첫 픽셀은 체력과 최대 체력의 하위·상위 바이트 쌍이고 두 번째는 세션, 허기, 효과 마스크, 이번 호출의 합성 여부입니다. 자동 EOF가 버스를 여는 동안에는 합성하지 않습니다.

아래 파일을 편집한 뒤 두 팩을 함께 다시 빌드하세요. [공통 템플릿](examples/vitals/shaders/effect.fsh)이 각 효과의 마스크를 검사합니다. 허기 20이면 원본 좌표를 유지합니다. 허기가 줄면 시간에 따라 샘플 위치가 축별로 최대 8픽셀 이동합니다. 왼쪽 아래 복원 영역에도 적용됩니다. 별개인 왼쪽 위 송신점 주변은 신호가 번지지 않도록 굴절을 줄입니다.

[hunger.glsl](examples/vitals/shaders/hunger.glsl) → `assets/mpost_hunger/shaders/post/effect.fsh`

```glsl
float missing = 1.0 - float(metadata.g) / 20.0;
if (missing <= 0.0) return;
// GameTime wraps each Minecraft day. Integer cycles keep the phase continuous at wrap.
float angle = 6.2831853 * uintBitsToFloat(asUint(row(ClockSampler, 0)));
vec2 wave = vec2(sin(600.0 * angle + texCoord.y * 7.0),
                 cos(420.0 * angle + texCoord.x * 6.0));
float amplitude = min(8.0, max(2.0, float(size.y) * 0.012));
// Keep the top-left command glyphs from being spread into the visible scene.
float glyphDistance = float(max(pixel.x - 42, size.y - pixel.y - 42));
float avoidGlyphs = smoothstep(0.0, 16.0, glyphDistance);
vec2 source = vec2(pixel) + wave * amplitude * missing * avoidGlyphs;
ivec2 samplePixel = clamp(ivec2(round(source)), ivec2(0), size - ivec2(1));
fragColor = texelFetch(SceneSampler, samplePixel, 0);
```

[health.glsl](examples/vitals/shaders/health.glsl) → `assets/mpost_health/shaders/post/effect.fsh`

```glsl
uvec4 values = row(VitalsSampler, 0);
float maximum = max(1.0, float(pair16(values.ba)));
float missing = 1.0 - clamp(float(pair16(values.rg)) / maximum, 0.0, 1.0);
fragColor.rgb = mix(fragColor.rgb, vec3(0.94, 0.055, 0.055), missing * 0.75);
```

<a id="support"></a>

### 4. 확인 및 문제 해결

아래 표는 계산상 기대값입니다. 실험용 생존 월드에서 자연스럽게 체력과 허기가 바뀔 때 각각 확인하세요.

| 증상 또는 조건 | 확인할 내용 |
|---|---|
| 체력 20/20, 허기 20 | 원래 색상 유지 |
| 체력 10/20, 허기 8 | 허기 결핍률 60%에 해당하는 굴절 후 빨강 37.5% 혼합 |
| 함수가 없음 | /datapack list enabled로 두 데이터팩과 ZIP 루트를 확인한 다음 /reload |
| 변화가 없음 | 아래 명령으로 점수와 증가하는 순번 확인. 만복·최대 체력이면 정상. 리소스팩 활성화 및 latest.log의 셰이더 오류 확인 |
| 점수만 바뀜 | storage의 fields, 슬롯 0 Display, 다른 시험 팩과의 충돌 확인. 두 효과를 각각 단독 초기화해 비교 |
| 이전 값이 남음 | 같은 세션의 캐시일 수 있음. stop → init으로 재등록. ACK는 CMD에서 읽을 수 없음 |

```mcfunction
/scoreboard players get #health mv_data
/scoreboard players get #max mv_data
/scoreboard players get #food mv_data
/scoreboard players get @s mv_seq
/data get storage mpost_vitals:wire fields
/data get entity @e[type=minecraft:text_display,tag=mpost_corner_0,limit=1] text
```
