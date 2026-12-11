#!/bin/bash
while_count=0
while [[ true ]]; do
if [[ "$while_count" == "1" ]]; then
  break
else
  echo -e "\\033[35;1mWhile-Count: $while_count \\033[0m"
      sleep 60
     while_count=$((while_count+1))
fi
done
