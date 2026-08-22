# Stopwatch & Watch (Basys-3)

Verilog로 설계한 스탑워치/시계 겸용 FND 표시 장치입니다. 하나의 보드에서 스위치로 시계와 스탑워치를 전환하고, 버튼으로 시간 설정·시작/정지·초기화를 수행합니다. 클래스 기반 SystemVerilog 검증 환경(mailbox/event로 구성한 generator-driver-monitor-scoreboard)으로 기능을 검증했습니다.

## 구성

```
rtl/    설계 소스 (Verilog)
sim/    검증용 테스트벤치 (SystemVerilog)
docs/   발표자료, 완료보고서
```

### rtl/

| 파일 | 설명 |
|---|---|
| `Top_system.v` | Watch/Stopwatch 두 datapath를 인스턴스화하고 `sw[0]`로 출력을 선택하는 최상위 모듈 |
| `control_unit_watch.v` | 시계 설정 모드 FSM. `sw2`로 IDLE_RUN/SET_MODE 전환, `sw1`+버튼으로 자리(초/분/시) 선택 |
| `control_unit_stopwatch.v` | 스탑워치 제어 FSM (STOP/RUN/CLEAR/MODE), up/down 카운트 모드 토글 |
| `watch_datapath.v` | 시계 데이터패스. 10ms tick + msec/sec/min/hour 4단 캐리 카운터, 설정 모드에서 버튼으로 자리별 증감 |
| `stopwatch_datapath.v` | 스탑워치 데이터패스. 100Hz tick + msec/sec/min/hour 4단 캐리 카운터, run/stop/clear/모드 지원 |
| `button_debounce.v` | 8비트 시프트 레지스터 기반 디바운서 + 상승엣지 검출로 1클럭 펄스 생성 |
| `fnd_controller.v` | 4자리 FND 멀티플렉싱 컨트롤러 (자릿수 분배, 세그먼트 디코딩) |

### sim/

| 파일 | 설명 |
|---|---|
| `TB_Top_System.sv` | `Top_system` 전체 검증 테스트벤치. transaction/generator/driver/monitor/scoreboard 클래스 + mailbox/event로 구성. 리셋 assertion, 5가지 시나리오(시계 자릿수 이동, 스탑워치 run/stop/clear/mode, 랜덤 조합)로 구동 |
| `TB_Top_System_behav.wcfg` | Vivado 시뮬레이션 파형 설정 |
| `button_debounce_standalone/` | `button_debounce` 단위 검증 단계에서 사용한 초기 버전. tick 게이팅 방식의 디바운서(`button_debounce.v`, `tick_generator.v`)를 `Top_System.v`로 묶고, `TB_Button_Debounce.sv`에서 같은 mailbox/event 기반 클래스 구조로 입력 카운트 임계값(threshold) 기반 PASS/FAIL 체크를 수행. 이후 `rtl/button_debounce.v`(클럭마다 샘플링하는 방식)로 개선되어 최종 설계에 통합됨 |

## 문서

- [발표자료](docs/발표자료.pdf)
- [완료보고서](docs/완료보고서.pdf)
