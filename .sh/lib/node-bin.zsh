# Prepend every node_modules/.bin from $PWD up to the git root (nearest first;
# falls back to $HOME or / outside a repo) to PATH,
# removing the ones added for the previous directory. Dirs already on PATH
# NOTE: only cd into repos you trust; local bins shadow global commands.

# no reset: re-sourcing must keep tracking dirs already added to PATH
typeset -ga _NODE_BIN_DIRS

_node_bin_update() {
	emulate -L zsh
	local dir=$PWD
	local -a found=()

	while :; do
		[[ -d $dir/node_modules/.bin ]] && found+=("$dir/node_modules/.bin")
		# -e: .git is a file in worktrees/submodules
		[[ -e $dir/.git || $dir == $HOME || $dir == / ]] && break
		dir=${dir:h}
	done

	# remove only the dirs we added last time
	local d
	for d in $_NODE_BIN_DIRS; do
		path=("${(@)path:#$d}")
	done

	# skip dirs that are already on PATH (we don't own those)
	local -a add=()
	for d in $found; do
		((${path[(Ie)$d]})) || add+=("$d")
	done

	path=($add $path)
	_NODE_BIN_DIRS=($add)
}

# run once at first prompt (after brew/fnm have set PATH), then on every cd
_node_bin_init() {
	_node_bin_update
	add-zsh-hook -d precmd _node_bin_init
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _node_bin_update
add-zsh-hook precmd _node_bin_init
