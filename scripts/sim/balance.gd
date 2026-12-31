class_name Balance
extends RefCounted
## Every limit of the game, in one place, so that it can be tuned after playing.
## Constants only. Values a pack may change are in assets/packs/<pack>/pack.json.

# Traits: length of a name after trimming, in characters.
const TRAIT_NAME_MIN_LENGTH := 1
const TRAIT_NAME_MAX_LENGTH := 80

# Projects, Relationships and the Archive.
## Slots shared by active Projects and Relationships, when a line of wizards begins.
const MAX_ACTIVE_CONTAINERS := 5
## The fewest slots a line can go on with: one for a Project, one for a Relationship.
const MIN_LINE_SLOTS := 2
## Entries in one container. A Project that reaches it is completed.
const MAX_ENTRIES_PER_CONTAINER := 3
## Experiments and Encounters in the Archive, together.
const MAX_ARCHIVE_ENTRIES := 4
## Traits that may be unchecked for each completed Project.
const COMPLETION_UNCHECKS := 1

# Lengths after trimming, in characters.
const CONTAINER_NAME_MIN_LENGTH := 1
const CONTAINER_NAME_MAX_LENGTH := 80
const ENTRY_TEXT_MIN_LENGTH := 1
const ENTRY_TEXT_MAX_LENGTH := 500
const CONCEPT_MIN_LENGTH := 1
const CONCEPT_MAX_LENGTH := 1500

# Movement: the die that moves the marker forward and the one that moves it back.
const FORWARD_DIE_SIDES := 10
const BACK_DIE_SIDES := 6

# Prompt packs.
## Largest whole number a pack may hold. Guards against typing slips.
const PACK_NUMBER_MAX := 1000
