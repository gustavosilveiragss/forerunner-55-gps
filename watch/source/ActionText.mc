import Toybox.Lang;

// Texto da ação de cada tipo de manobra, indexado pelo código de ManeuverKind. A posição 0 não é usada.
module ActionText {
    function all() as Array<String> {
        return (
            [
                "",
                Text.load(Rez.Strings.ActionSlightLeft),
                Text.load(Rez.Strings.ActionLeft),
                Text.load(Rez.Strings.ActionSharpLeft),
                Text.load(Rez.Strings.ActionSlightRight),
                Text.load(Rez.Strings.ActionRight),
                Text.load(Rez.Strings.ActionSharpRight),
                Text.load(Rez.Strings.ActionUTurn),
                Text.load(Rez.Strings.ActionArrive),
            ] as Array<String>
        );
    }
}
