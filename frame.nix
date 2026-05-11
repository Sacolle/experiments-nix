{ lib }:
{
	# WIP

	base = { 
		_cmd = []; 
		__toString = self: 
			map (op: op self) self._cmd 
			|> lib.strings.concatStringsSep "\n";
		__functor = self: item: if builtins.isFunction item then item self else item;
	};

	pushCmd = cmd: state: state // { 
		_cmd = state._cmd ++ [(
			if builtins.isFunction cmd then cmd 
			else (_s: cmd)
		)]; 
	};

	register = key: val: state: 
		let
			key-str = state key;
			val-str = state val;
		in
		assert lib.assertMsg (not <| builtins.hasAttr key-str state) 
			"O valor key deve ser único no set. Set já contém ${key-str}";
		state // { "${key-str}" = val-str; };

	unregister = key: state: 
		let
			key-str = evalWithState key state;
		in
		assert lib.assertMsg (builtins.hasAttr key-str state) 
			"O valor de key não existe no set para ser removido. ${key-str} não está presente";
		builtins.removeAttrs state [ key-str ];

	update = key: val: state: 
		let
			key-str = evalWithState key state;
			val-str = evalWithState val state;
		in
		assert lib.assertMsg (builtins.hasAttr key-str state) 
			"O valor de key não existe no set para ser atualizado. ${key-str} não está presente";
		state // { "${key-str}" = val-str; };
	
	# essa função não está pronta, pois adicionar "~/stuff/coisa" cria uma entrada no state
	# "~/stuff/coisa" = "~/stuff/coisa", que não é muito legal
	# talvez seja mais interessante ter um addDir que pede um nome também
	# e um addDirInDir que dai recebe um nome e coloca ele em um diretório específico
	# que pode ser útil e já builda o comando corretamente

	## Commands

	mkDir = dirkey: dirname: state:
		state |>
		register dirkey dirname |> 
		pushCmd (state: "mkdir -p ${state.${state dirname}}");
	
	mvFile = from: to: state: 
		state |> 
		update from to |> # need to update the to to include the file in the from
		pushCmd (state: "mv ${state.${state from}} ${state.${state to}}")
		

	# Um problema também é como que eu acesso os valores do estado para passar os argumentos para mkDir
	# Se eu quisesse fazer um diretório ~/coisa, seria ideal usar o nome já declarado 
	# poderia, opcionalmente, cada parâmetro receber s, da forma State -> String
	# para todos os args eu precisaria usar um attrSet e talvez seja útil no futuro para passar configs
	# base |> mkDir "home" "~" |> mkDir "coisa" (s: "${s."home"}/${coisa}")
}


