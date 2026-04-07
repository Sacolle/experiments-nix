# Flake para Rodar experimentos no PCAD

O flake atual é feito para facilitar projetos experimentais no PCAD.

A ideia é usar a interface do `nix` ao invés de bash puro.

O flake disponibiliza a função `mkExperiment`, que recebe:
- pkgs do Nix
- Um arquivo CSV
- Uma função Nix que roda o programa
    - Essa função tem como argumentos um `AttrSet` cujos campos são os cabeçalhos do CSV.

## Exemplo

Um exemplo de uso é o seguinte:
```nix
{
    description = "A flake to test mkExperiment locally";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
        experiments.url = "github:<path-to-flake>"; 
    };
    outputs = { self, nixpkgs, experiments }: 
    let
        system = "x86_64-linux"; 
        pkgs = import nixpkgs { inherit system; };

        myTestScript = experiments.lib.mkExperiment {
            inherit pkgs; 
            
            csvFile = ./data.csv;
            buildScript = ''
                echo "Pretending to compile..."
                BIN="test-bin"
            '';
            
            bashRunFn = { foo, bar, ... }: ''
                echo "Running ./$BIN with foo=${foo} and bar=${bar}"
            '';
        };
    in
    {
        packages.${system}.default = myTestScript;
    };
}
```

Para gera o CSV, escreve-se `nix build <path-to-folder-of-flake>`.
Isso vai gerar o arquivo na `nix/store/`, linkando localmente via `results/bin`.

## Integrando no Pipeline

Caso você já use `nix develop` para obter os pacotes necessários para executar o código. 
Realize a seguinte operação no seu `run.slurm`:
```bash
#!/bin/bash
#SBATCH --job-name=fletcher
#SBATCH --partition=poti
#SBATCH --nodes=1
#SBATCH --time=04:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euxo pipefail

FLAKE_DIR=<DIR>
RUN_SCRIPT=$(nix build <PATH_TO_FOLDER_WITH_NIX> --no-link --print-out-paths)/bin/run-experiment

nix develop $FLAKE_DIR -c bash $RUN_SCRIPT
```

