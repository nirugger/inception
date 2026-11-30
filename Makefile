.PHONY: up, down


up:
	mkdir -p /home/nirugger/data/wordpress /home/nirugger/data/mariadb
	cd srcs/; docker compose up --build -d

down:
	cd srcs/; docker compose down

fclean: down
	sudo rm -rf /home/nirugger/data/*
