.PHONY: all up down clean fclean re


COMPOSE = docker compose -f srcs/docker-compose.yml
DATA    = /home/nirugger/data


all: up

up:
	mkdir -p $(DATA)/wordpress $(DATA)/mariadb
	$(COMPOSE) up --build -d

down:
	$(COMPOSE) down

clean: down

fclean:
	$(COMPOSE) down --rmi all -v
	sudo rm -rf $(DATA)/*

re: fclean all