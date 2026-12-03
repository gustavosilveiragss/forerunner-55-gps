import Toybox.Communications;
import Toybox.Lang;

// Pedido ao servidor com o token embutido no app. Respostas e erros chegam como JSON.
module ServerApi {
    function request(
        path as String,
        httpMethod as Communications.HttpRequestMethod,
        callback as (Method(code as Number, data as Dictionary or String or Null) as Void)
    ) as Void {
        var headers = ({ "Authorization" => "Bearer " + ServerConfig.TOKEN }) as Dictionary<String, String>;
        Communications.makeWebRequest(
            ServerConfig.BASE_URL + path,
            null,
            {
                :method => httpMethod,
                :headers => headers,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            callback
        );
    }

    // Envia um JSON ao servidor. A resposta chega como JSON.
    function send(
        path as String,
        body as Dictionary<Object, Object>,
        callback as (Method(code as Number, data as Dictionary or String or Null) as Void)
    ) as Void {
        var headers =
            ({
                "Authorization" => "Bearer " + ServerConfig.TOKEN,
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON,
            }) as Dictionary<String, Object>;
        Communications.makeWebRequest(
            ServerConfig.BASE_URL + path,
            body,
            {
                :method => Communications.HTTP_REQUEST_METHOD_POST,
                :headers => headers,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            callback
        );
    }
}
