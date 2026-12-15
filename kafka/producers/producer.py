from confluent_kafka import Producer
import json

config = {
    "bootstrap.servers": "lab-kafka-kafka-bootstrap.kafka.svc:9092",
    "acks": "all",
    "enable.idempotence": True,
    "message.timeout.ms": 30000
}

producer = Producer(config)

order = {
    "order_id": "ORD-001",
    "customer_id": "CUST-001",
    "product_id": "PROD-001",
    "quantity": 2
}


def delivery_report(err, msg):
    if err is not None:
        print(f"Delivery failed: {err}")
    else:
        print(
            f"Delivered: topic={msg.topic()}, "
            f"partition={msg.partition()}, "
            f"offset={msg.offset()}"
        )


for i in range(100):
    order["order_id"] = f"ORD-{i + 1000}"

    producer.produce(
        topic="orders",
        key=order["order_id"],
        value=json.dumps(order),
        on_delivery=delivery_report
    )
    producer.poll(0)

remaining = producer.flush(35)

print(f"Pending messages: {remaining}")