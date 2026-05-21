# Flake para Rodar experimentos no PCAD

O flake atual é feito para facilitar projetos experimentais no PCAD.

A ideia é usar a interface do `nix` ao invés de bash puro.

O flake disponibiliza a função `mkExperiment`, que recebe:
- pkgs do Nix
- Um arquivo CSV
- Uma função Nix que roda o programa
    - Essa função tem como argumentos um `AttrSet` cujos campos são os cabeçalhos do CSV.
    - Há uma validação em tempo de execução

## Exemplo

Um exemplo de uso é o seguinte:
```nix
{
    description = "A flake to test mkExperiment locally";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
        experiments.url = "github:<path-to-flake>"; 
        program.url = "github:<path-to-programs-flake>"
    };
    outputs = { self, nixpkgs, experiments, program }: 
    let
        system = "x86_64-linux"; 
        pkgs = import nixpkgs { inherit system; };

        my-program = "${program.packages.${system}.default}/bin/<name>";

        myTestScript = experiments.lib.mkExperiment {
            inherit pkgs; 
            
            csvFile = ./data.csv;

            preamble = '''';
            
            bashRunFn = { foo, bar, ... }: ''
                ${my-program} ${foo} ${bar}"
            '';

            postamble = '''';
        };
    in
    {
        packages.${system}.default = myTestScript;
    };
}
```

## Integrando no Pipeline


O repositório também contém o `bash` `np`, que é um _wrapper_ em torno de 
[nix-portable](https://github.com/davhau/nix-portable) configurado para uso no PCAD. Adicione ele no no diretório
`~/.local/bin`

```bash
#!/bin/bash
#SBATCH --job-name=fletcher
#SBATCH --partition=poti
#SBATCH --nodes=1
#SBATCH --time=04:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euxo pipefail

np nix run <path-to-experiment-directory>
```

Há como usar o `nix` por sí só no PCAD, porém precisa dar uma mexida.
https://discourse.nixos.org/t/native-nix-or-nix-portable/77608


