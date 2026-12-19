import Foundation
import Testing
@testable import MeteoAMWidget

@Test func parsesMeteoAMPayloadAndIgnoresSentinelLastDay() throws {
    let sampleJSON = """
    {
      "timeseries": [
        "2026-12-19T10:00:00Z",
        "2026-12-19T11:00:00Z",
        "2026-12-19T12:00:00Z",
        "2026-12-20T09:00:00Z"
      ],
      "pointlist": [[41.9028, 12.4964]],
      "paramlist": ["2t","r","pmsl","tpp","wdir","wcar","wspd","wkmh","2tf","icon"],
      "extrainfo": {
        "elapsed": 0.21,
        "models": {"ecmwf":"2026121900","icon_it":"2026121900"},
        "elevation": 69,
        "timezone": "Europe/Rome",
        "stats": [
          {"localDate":"2026-12-19T00:00:00+01:00","maxCelsius":17,"minCelsius":14,"maxFahrenheit":62,"minFahrenheit":57,"icon":"10"},
          {"localDate":"2026-12-20T00:00:00+01:00","maxCelsius":16,"minCelsius":13,"maxFahrenheit":61,"minFahrenheit":55,"icon":"08"},
          {"localDate":"2026-12-21T00:00:00+01:00","maxCelsius":"-","minCelsius":"-","maxFahrenheit":"-","minFahrenheit":"-","icon":"-"}
        ]
      },
      "datasets": {
        "0": {
          "0": {"0":16,"1":17,"2":16,"3":15},
          "1": {"0":72,"1":70,"2":75,"3":85},
          "2": {"0":1013,"1":1012,"2":1011,"3":1008},
          "3": {"0":10,"1":0,"2":45,"3":90},
          "4": {"0":195,"1":203,"2":210,"3":170},
          "5": {"0":"S-SW","1":"S-SW","2":"SW","3":"S"},
          "6": {"0":6,"1":7,"2":8,"3":10},
          "7": {"0":11,"1":12,"2":15,"3":18},
          "8": {"0":61,"1":62,"2":61,"3":59},
          "9": {"0":"04","1":"06","2":"08","3":"09"}
        }
      }
    }
    """

    let data = try #require(sampleJSON.data(using: .utf8))
    let formatter = ISO8601DateFormatter()
    let now = try #require(formatter.date(from: "2026-12-19T11:20:00Z"))

    let snapshot = try MeteoAMService.parse(data: data, location: .rome, now: now)

    #expect(snapshot.location.name == "Roma")
    #expect(snapshot.elevationMeters == 69)
    #expect(snapshot.current.temperatureC == 17)
    #expect(snapshot.current.windSpeedKnots == 7)
    #expect(snapshot.current.windSpeedKmh == 12)
    #expect(snapshot.current.windCardinal == "S-SW")
    #expect(snapshot.current.iconCode == "06")
    #expect(snapshot.hourly.count == 3) // 11:00, 12:00, next day 09:00
    #expect(snapshot.daily.count == 2) // 2026-12-21 with "-" skipped
    #expect(snapshot.daily[0].maxC == 17)
    #expect(snapshot.daily[0].minC == 14)
    #expect(snapshot.daily[0].maxPrecipitationProbability == 45)
    #expect(snapshot.daily[1].maxPrecipitationProbability == 90)
    #expect(snapshot.modelsSummary == "ICON-IT 00Z · ECMWF 00Z")
}

@Test func mapsMeteoAMIconCodesCorrectly() {
    #expect(MeteoAMCondition.from(iconCode: "01").label == "Sereno")
    #expect(MeteoAMCondition.from(iconCode: "01").isNight == false)
    #expect(MeteoAMCondition.from(iconCode: "31").isNight == true)
    #expect(MeteoAMCondition.from(iconCode: "10").sfSymbol == "cloud.bolt.rain.fill")
    #expect(MeteoAMCondition.from(iconCode: "16").sfSymbol == "cloud.snow.fill")
}
