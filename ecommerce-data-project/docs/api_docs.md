git bash 
curl -s https://localhost:8000/health
{"status":"ok"}

curl -i -s -H "X-API-Key: ******" "http://localhost:8000/orders?page=1&page_size=2"
HTTP/1.1 200 OK
date: Sun, 27 Dec 2026 14:08:55 GMT
server: uvicorn
content-length: 657
content-type: application/json

{"page":1,"page_size":2,"total":600,"has_next":true,"data":[{"order_id":"ORD005001","customer_id":"CUS000834","order_date":"2026-07-01T18:57:00+07:00","status":"completed","shipping_city":"Bac Ninh","channel":"mobile_app","order_total":"19156500.00","source_system":"ecommerce_api","created_at":"2026-07-01T18:57:00+07:00","updated_at":"2026-07-01T20:41:00+07:00"},{"order_id":"ORD005002","customer_id":"CUS000635","order_date":"2026-07-01T20:47:00+07:00","status":"pending","shipping_city":"Vinh","channel":"web","order_total":"7092000.00","source_system":"ecommerce_api","created_at":"2026-07-01T20:47:00+07:00","updated_at":"2026-07-01T21:22:00+07:00"}]}


curl -i -s -H "X-API-Key: wrong-key" "http://localhost:8000/orders?page=1&page_size=2"
HTTP/1.1 401 Unauthorized
date: Sun, 27 Dec 2026 14:18:24 GMT
server: uvicorn
content-length: 28
content-type: application/json

{"detail":"Invalid API key"}


curl -s -H "X-API-Key: ******" "http://localhost:8000/orders?page=1&page_size=2" | python -m json.tool
{
    "page": 1,
    "page_size": 2,
    "total": 600,
    "has_next": true,
    "data": [
        {
            "order_id": "ORD005001",
            "customer_id": "CUS000834",
            "order_date": "2026-07-01T18:57:00+07:00",
            "status": "completed",
            "shipping_city": "Bac Ninh",
            "channel": "mobile_app",
            "order_total": "19156500.00",
            "source_system": "ecommerce_api",
            "created_at": "2026-07-01T18:57:00+07:00",
            "updated_at": "2026-07-01T20:41:00+07:00"
        },
        {
            "order_id": "ORD005002",
            "customer_id": "CUS000635",
            "order_date": "2026-07-01T20:47:00+07:00",
            "status": "pending",
            "shipping_city": "Vinh",
            "channel": "web",
            "order_total": "7092000.00",
            "source_system": "ecommerce_api",
            "created_at": "2026-07-01T20:47:00+07:00",
            "updated_at": "2026-07-01T21:22:00+07:00"
        }
    ]
}

Command: curl -s -H "X-API-Key: ******" "http://localhost:8000/orders?updated_after=2026-07-01T12:00:00Z"
Response: total=234 | has_next=true
