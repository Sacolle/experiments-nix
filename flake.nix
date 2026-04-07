{
    description = "A flake exporting custom library functions";

    inputs = { };

    outputs = { self, nixpkgs }: 
    let
        mkExperiment = { 
            pkgs,
            csvFile, 
            preamble ? "",
            postamble ? "",
            buildScript ? "", 
            bashRunFn
        }:
        let
            lib = pkgs.lib;
            concat = lib.concatStringsSep;
            optString = bool: str: concat "" (lib.optional bool str);
            expectedArgNames = builtins.attrNames (builtins.functionArgs bashRunFn);

            csvContent = builtins.readFile csvFile;
      
            lines = builtins.filter (l: l != "") (lib.splitString "\n" csvContent);
      
            headers = lib.splitString "," (builtins.head lines);
            dataRows = builtins.tail lines;

            missingArgs = builtins.filter (arg: !(builtins.elem arg headers)) expectedArgNames;
            validation = lib.assertMsg (missingArgs == []) ''
                Atributo bashRunFn é uma função que espera que todos os argumentos tenham os mesmos
                nomes que as colunas do .csv . 
                O cabeçário da tabela é [${builtins.head lines}] 
                enquanto a função tem os argumentos [${concat ", " expectedArgNames}],
                faltando [${concat ", " missingArgs}].
            '';
      
            rowToAttrs = rowStr:
            let
                values = lib.splitString "," rowStr;
                # Zip the headers and values together to buildScript the attribute set
                pairs = lib.zipListsWith (name: value: { inherit name value; }) headers values;
            in
                builtins.listToAttrs pairs;
            
            printValues = rowStr: 
            let 
                row = lib.splitString "," rowStr;
                values = lib.zipListsWith (name: v: ''echo "${name}: ${builtins.toString v}"'') headers row;
                bar = ''echo "============================="'';
            in
                "${bar}\n${concat "\n" values}\n${bar}";

            generatedCommands = map (row: "${printValues row}\n${bashRunFn (rowToAttrs row)}") dataRows;

        in
        assert validation;
        # Write the final script using writeShellScriptBin
        pkgs.writeShellScriptBin "run-experiment" ''
            set -euox pipefail

            ${optString (preamble != "") ''echo "=== Running Preamble ==="''} 
            ${preamble}            

            ${optString (buildScript != "") ''echo "=== Starting Build ==="''} 
            ${buildScript}

            echo "=== Running Experiments ==="
            ${lib.concatStringsSep "\n" generatedCommands}

            ${optString (postamble != "") ''echo "=== Running Postamble ==="''} 
            ${postamble}
              
            echo "=== Done ==="
        '';
    in
    {
        lib = {
            inherit mkExperiment;
        };
    };
}
