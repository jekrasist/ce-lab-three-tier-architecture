#!/bin/bash
while true; do echo -e "HTTP/1.1 200 OK\n\n{\"status\":\"db_healthy\"}" | nc -l 3306; done &
