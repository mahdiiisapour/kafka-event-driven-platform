from confluent_kafka import Consumer
import json

config = {
    "bootstrap.servers": "lab-kafka-kafka-bootstrap.kafka.svc:9092",
    "group.id": "inventory-service",
    "auto.offset.reset": "earliest",
    "enable.auto.commit": False
}

consumer = Consumer(config)

consumer.subscribe(["orders"])

try:
    while True:
        msg = consumer.poll(1.0)

        if msg is None:
            continue

        if msg.error():
            raise RuntimeError(msg.error())

        order = json.loads(msg.value())

        print(
            f"Processing order: {order['order_id']} "
            f"| Partition: {msg.partition()} "
            f"| Offset: {msg.offset()}"
        )

        consumer.commit(message=msg, asynchronous=False)

except KeyboardInterrupt:
    print("Consumer stopped")

finally:
    consumer.close()