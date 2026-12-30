# Fit3 Connect

Nieoficjalny projekt aplikacji iOS do eksperymentowania z komunikacją Bluetooth Low Energy (BLE) z opaską Samsung Galaxy Fit3.

**Status:** wczesny szkielet projektu, nie jest to gotowa aplikacja ani potwierdzona implementacja protokołu Fit3. Samsung nie oferuje oficjalnej obsługi Galaxy Fit3 na iOS. Odczyt danych, powiadomienia i działanie w tle wymagają testów na prawdziwym urządzeniu.

## Założenia
- interfejs w języku polskim;
- wyszukiwanie urządzeń BLE i próba połączenia;
- odkrywanie dostępnych usług i charakterystyk;
- rozwijanie funkcji dopiero po potwierdzeniu, jakie dane opaska rzeczywiście udostępnia.

## Wymagania
- iPhone z obsługą BLE;
- iOS 16 lub nowszy;
- Xcode na macOS do zbudowania i uruchomienia aplikacji.

## Ograniczenia
Nie zakładamy, że usługi ani identyfikatory protokołu znane z innych urządzeń Samsung działają z Fit3. Nie deklarujemy synchronizacji kroków, tętna, snu ani powiadomień, dopóki nie zostaną poprawnie odczytane i zweryfikowane. Nieoficjalna komunikacja może przestać działać po aktualizacji firmware opaski lub iOS.
