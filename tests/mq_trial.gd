extends RefCounted
## Merge-queue trial only (branch mq-trial, never merged to main): PR X changes this word,
## PR Y checks it. Each passes alone; together they fail, and the queue must reject the second.


static func greeting() -> String:
	return "hello"
