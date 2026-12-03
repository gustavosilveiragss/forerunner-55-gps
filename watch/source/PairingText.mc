import Toybox.Lang;

// O código de seis símbolos aparece em dois grupos de três, que se leem e se digitam melhor.
module PairingText {
    const GROUP_SIZE = 3;

    function spaced(code as String) as String {
        if (code.length() <= GROUP_SIZE) {
            return code;
        }

        return (code.substring(0, GROUP_SIZE) as String) + " " + (code.substring(GROUP_SIZE, code.length()) as String);
    }
}
