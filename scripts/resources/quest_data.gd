class_name QuestData
extends GameResource

enum QuestType { KILL_COUNT, SURVIVE_TIME, COLLECT, TALK }

@export var quest_type: QuestType = QuestType.KILL_COUNT
@export var target_count: int = 1
@export var gold_reward: int = 50
@export var xp_reward: int = 100
