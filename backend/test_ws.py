import asyncio, json, sys
import websockets

async def main(token, file_id):
    url = f"ws://127.0.0.1:8000/ws/files/{file_id}/?token={token}"
    async with websockets.connect(url) as ws:
        print("Connecté, en écoute...")
        while True:
            print(json.loads(await ws.recv()))

asyncio.run(main(sys.argv[1], sys.argv[2]))