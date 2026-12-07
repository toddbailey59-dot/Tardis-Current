#!/bin/sh
# args: latitude longitude fahrenheit|celsius
lat="$1"
lon="$2"
unit="$3"
curl -s --max-time 10 \
    "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&timezone=auto&forecast_days=7&temperature_unit=$unit"
