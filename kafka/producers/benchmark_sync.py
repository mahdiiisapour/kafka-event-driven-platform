from confluent_kafka import Producer
import json
import time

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

successful = 0
failed = 0


def delivery_report(err, msg):
    global successful, failed

    if err is not None:
        failed += 1
    else:
        successful += 1


start = time.perf_counter()

for i in range(10000):
    order["order_id"] = f"ORD-{i + 1000}"

    producer.produce(
        topic="orders",
        key=order["order_id"],
        value=json.dumps(order),
        on_delivery=delivery_report
    )
    remaining = producer.flush(35)


    producer.poll(0)


end = time.perf_counter()

duration = end - start
throughput = successful / duration

print(f"Successful messages: {successful}")
print(f"Failed messages: {failed}")
print(f"Pending messages: {remaining}")
print(f"Duration: {duration:.3f} seconds")
print(f"Throughput: {throughput:.2f} messages/sec")