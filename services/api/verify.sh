#!/bin/bash
FAILED=0
ok(){ echo "  OK   $1"; }
bad(){ echo "  FAIL $1"; FAILED=1; }
echo "ZanNext Backend Verification"
echo "----------------------------"
SVC=$(systemctl --user is-active local-zannext-backend)
[ "$SVC" = "active" ] && ok "service active" || bad "service is $SVC"
H=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/health)
[ "$H" = "200" ] && ok "GET /health = 200" || bad "GET /health = $H"
L=$(curl -s -X POST http://localhost:8000/auth/login -H "Content-Type: application/json" -d "{\"email\":\"ibrahimutalibu@gmail.com\",\"password\":\"ZanNext2026dev\"}")
TOK=$(echo "$L" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get(\"access_token\",\"\"))" 2>/dev/null)
[ -n "$TOK" ] && ok "admin login" || bad "admin login"
ME=$(curl -s http://localhost:8000/auth/me -H "Authorization: Bearer $TOK" | python3 -c "import sys,json; print(json.load(sys.stdin).get(\"email\",\"\"))" 2>/dev/null)
[ "$ME" = "ibrahimutalibu@gmail.com" ] && ok "auth/me = $ME" || bad "auth/me = $ME"
N=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/auth/me)
[ "$N" = "401" ] && ok "no-token = 401" || bad "no-token = $N"
U=$(curl -s "http://localhost:8000/users" | python3 -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null)
[ "$U" -ge 3 ] && ok "users: $U (≥ 3 real)" || bad "users count = $U"
P=$(curl -s "http://localhost:8000/products" | python3 -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null)
[ "$P" = "7" ] && ok "7 real products" || bad "products count = $P"
C=$(curl -s "http://localhost:8000/categories" | python3 -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null)
[ "$C" = "16" ] && ok "16 categories" || bad "categories = $C"
echo "----------------------------"
[ "$FAILED" = "0" ] && { echo "ALL CHECKS PASSED"; exit 0; } || { echo "SOME CHECKS FAILED"; exit 1; }
