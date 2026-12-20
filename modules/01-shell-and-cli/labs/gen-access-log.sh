#!/bin/bash
# 生成一份模拟的 nginx 访问日志：~/lab01/access.log（10:00 - 10:59，约 8000 行）
# 日志里藏了几件"事故"，留给你用 grep / awk / sort / uniq 去发现（剧透警告：先别读下面的代码）。
#
# 每行格式（以空格分隔的字段编号）：
#   $1 IP   $4 [时间   $6 "方法   $7 路径   $9 状态码   $10 字节数   $12 "UA"   $13 响应耗时(秒)
set -euo pipefail

out_dir="$HOME/lab01"
mkdir -p "$out_dir"
day=$(LC_ALL=C date +%d/%b/%Y)

awk -v seed="${SEED:-42}" -v day="$day" '
BEGIN {
  srand(seed)
  np  = split("/ /index.html /api/users /api/users /api/orders /api/products /api/products /static/app.js /static/style.css /login /health /health", paths, " ")
  nua = split("Mozilla/5.0 Mozilla/5.0 Mozilla/5.0 curl/8.5.0 okhttp/4.12 Go-http-client/1.1", uas, " ")
  for (i = 1; i <= 40; i++) {
    net = (i % 2) ? "192.0.2." : "198.51.100."
    pool[i] = net int(rand() * 250 + 2)
  }

  for (t = 0; t < 3600; t++) {
    mm = int(t / 60); ss = t % 60
    ts = sprintf("[%s:10:%02d:%02d +0000]", day, mm, ss)

    # 正常流量：每秒 1-3 个请求，少数 IP 特别活跃
    n = 1 + int(rand() * 3)
    for (k = 0; k < n; k++) {
      ip   = pool[int(rand() * rand() * 40) + 1]
      path = paths[int(rand() * np) + 1]
      ua   = uas[int(rand() * nua) + 1]
      method = (path == "/login" && rand() < 0.5) ? "POST" : "GET"

      r = rand(); status = 200
      if (r < 0.10)  status = 304
      if (r < 0.03)  status = 404
      if (r < 0.004) status = 500
      lat = 0.005 + rand() * 0.2

      # （剧透）
      if (path == "/api/orders" && mm >= 42 && mm <= 44 && rand() < 0.85) {
        status = 502; lat = 5 + rand() * 0.01
      }

      bytes = (status == 200) ? int(200 + rand() * 5000) : (status == 304 ? 0 : int(150 + rand() * 200))
      printf "%s - - %s \"%s %s HTTP/1.1\" %d %d \"-\" \"%s\" %.3f\n", ip, ts, method, path, status, bytes, ua, lat
    }

    # （剧透）
    if (mm >= 15 && mm < 20) {
      for (k = 0; k < 2; k++)
        printf "203.0.113.66 - - %s \"POST /wp-login.php HTTP/1.1\" 404 162 \"-\" \"python-requests/2.31\" %.3f\n", ts, 0.002 + rand() * 0.003
    }
  }
}' > "$out_dir/access.log"

echo "已生成 $out_dir/access.log（$(wc -l < "$out_dir/access.log") 行）"
