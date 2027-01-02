# 내 장사 점검 (OwnerProfit)

자영업 사장님이 "매출 ≠ 이익"을 몸으로 알게 하는 iPad 최적화 iOS 앱.
매출과 비용을 트리로 쪼개 들어가며 **사장님 월급 · 시급**을 계산한다.

- Xcode 15+, iOS 17+ (SwiftUI, Observation)
- 서버 없음. 모든 데이터는 Documents/business.json 에만 저장.
- `BusinessStore.minimumWages` 에 해마다 8월에 고시되는 다음 해 최저임금을 한 줄 더할 것.
- `Industry.costRatios` 는 거친 기본값. 출처 있는 업종 통계로 교체 권장.

## 구조
- `Models/Node.swift` — 재귀 노드. 자식이 생기면 부모 값은 자식 합 + 미분류(감으로 적은 금액 − 자식 합).
- `Models/Industry.swift` — 업종 기본 비율, 쪼개기 제안 항목.
- `Store/BusinessStore.swift` — 트리 상태, 저장, 순이익/월급/시급/범위 계산.
- `Views/` — NavigationSplitView(사이드바 트리 / 상세·결과).
