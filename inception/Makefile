all:
	mkdir -p /home/$(USER)/data/db /home/$(USER)/data/wordpress
	docker-compose -f srcs/docker-compose.yml up --build -d

down:
	docker-compose -f srcs/docker-compose.yml down

re: down all

clean:
	docker-compose -f srcs/docker-compose.yml down --volumes --rmi all

fclean: clean
	rm -rf /home/$(USER)/data

.PHONY: all down re clean fclean
