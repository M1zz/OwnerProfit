#!/usr/bin/env python3
"""스크린샷용 예시 데이터(business.json)를 만든다. 사용: screenshot_seed.py <저장할 경로>"""
import json, sys, uuid

MAN = 10_000

def node(name, kind, amount=0, children=(), **extra):
    n = {"id": str(uuid.uuid4()), "name": name, "kind": kind, "amount": amount * MAN,
         "isEstimated": False, "isOwner": False, "hoursPerDay": 10, "daysPerWeek": 6,
         "children": list(children)}
    n.update(extra)
    return n

def r(name, amount=0, children=(), **e): return node(name, "revenue", amount, children, **e)
def c(name, amount=0, children=(), **e): return node(name, "cost", amount, children, **e)

revenue = r("매출", estimate=2600 * MAN, children=[r("홀", 1000), r("배달", 1300), r("포장", 300)])
cost = c("비용", estimate=2400 * MAN, children=[
    c("재료", children=[c("육류·생선", 620), c("채소·과일", 110), c("소스·양념", 90), c("음료·주류", 70), c("포장재", 90)]),
    c("사람", children=[c("알바·직원", 380), c("사장님 본인", isOwner=True, hoursPerDay=11, daysPerWeek=6)]),
    c("자리", children=[c("임대료", 220), c("관리비", 25), c("전기·가스·수도", 95)]),
    c("수수료", children=[c("배달앱 중개", 390, isEstimated=True, estimateRatio=0.30), c("카드 결제", 35)]),
    c("세금", children=[c("부가세 적립", 140)]),
    c("기타", children=[c("대출 이자", 45)]),
])
doc = {"industryName": "외식(식당·치킨·분식)", "targetMonthlyPay": 300 * MAN,
       "ownerGuessPay": 350 * MAN, "revenue": revenue, "cost": cost}
json.dump(doc, open(sys.argv[1], "w"), ensure_ascii=False)
