import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;

// Grava a atividade com o esporte escolhido em Configurações (ciclismo por padrão). Pausar a gravação é parar a sessão
// e retomar é iniciá-la de novo.
// Cinco campos do desenvolvedor entram em cada registro do .fit (progresso, desvio, estado, busca e tempo da busca),
// para o diário sobreviver mesmo sem o celular.
class Recorder {
    const FIELD_ALONG = 0;
    const FIELD_OFF = 1;
    const FIELD_STATE = 2;
    const FIELD_MODE = 3;
    const FIELD_MILLISECONDS = 4;
    const FIELD_COUNT = 5;
    const MAX_UINT16 = 65535;

    private var session as ActivityRecording.Session? = null;
    private var fields as Array<FitContributor.Field?> = new Array<FitContributor.Field?>[FIELD_COUNT];

    // Sem a sessão a navegação segue e só a gravação se perde. Devolve se a gravação começou.
    function start() as Boolean {
        try {
            var created = ActivityRecording.createSession({
                :name => Text.load(Rez.Strings.AppName),
                :sport => Activities.sport(Activities.current),
                :subSport => Activity.SUB_SPORT_GENERIC,
            });

            createFields(created);
            created.start();
            session = created;

            return true;
        } catch (exception) {
            Log.write("error", "recorder " + exception.getErrorMessage());
            session = null;
            return false;
        }
    }

    // Campos que não puderem ser criados ficam de fora e o resto da gravação segue.
    private function createFields(created as ActivityRecording.Session) as Void {
        try {
            fields[FIELD_ALONG] = createField(created, "along", FIELD_ALONG, FitContributor.DATA_TYPE_UINT32, "m");
            fields[FIELD_OFF] = createField(created, "off_route", FIELD_OFF, FitContributor.DATA_TYPE_UINT16, "m");
            fields[FIELD_STATE] = createField(created, "state", FIELD_STATE, FitContributor.DATA_TYPE_UINT8, "");
            fields[FIELD_MODE] = createField(created, "search_mode", FIELD_MODE, FitContributor.DATA_TYPE_UINT8, "");
            fields[FIELD_MILLISECONDS] = createField(
                created,
                "search_ms",
                FIELD_MILLISECONDS,
                FitContributor.DATA_TYPE_UINT16,
                "ms"
            );
        } catch (exception) {
            Log.write("error", "fit fields " + exception.getErrorMessage());
        }
    }

    private function createField(
        created as ActivityRecording.Session,
        name as String,
        id as Number,
        type as FitContributor.DataType,
        units as String
    ) as FitContributor.Field {
        return created.createField(name, id, type, {
            :mesgType => FitContributor.MESG_TYPE_RECORD,
            :units => units,
        });
    }

    // Chamado a cada posição: o valor mais recente entra no próximo registro do .fit.
    function record(guidance as Guidance, searchMilliseconds as Number) as Void {
        var progress = guidance.progress;
        setField(FIELD_ALONG, progress.along.toNumber());
        setField(FIELD_OFF, progress.offMeters < MAX_UINT16 ? progress.offMeters.toNumber() : MAX_UINT16);
        setField(FIELD_STATE, guidance.state);
        setField(FIELD_MODE, progress.searchMode);
        setField(FIELD_MILLISECONDS, searchMilliseconds < MAX_UINT16 ? searchMilliseconds : MAX_UINT16);
    }

    private function setField(index as Number, value as Number) as Void {
        var field = fields[index];
        if (field != null) {
            field.setData(value);
        }
    }

    function pause() as Void {
        var current = session;
        if (current != null && current.isRecording()) {
            current.stop();
        }
    }

    function resume() as Void {
        var current = session;
        if (current != null && !current.isRecording()) {
            current.start();
        }
    }

    function finish(save as Boolean) as Void {
        var current = session;
        if (current == null) {
            return;
        }

        pause();
        if (save) {
            current.save();
        } else {
            current.discard();
        }

        session = null;
    }
}
