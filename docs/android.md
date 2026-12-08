# 안드로이드 폰에서 돌려 보기 (Godot 4.6 시범판)

## 한 번만 준비
1. Godot 4.6(표준판)을 받아 이 폴더의 `project.godot`를 연다.
2. 편집기 → **내보내기 템플릿 관리** → 4.6 템플릿 내려받기.
3. JDK 17과 Android SDK(Android Studio로 설치)를 깔고, 편집기 설정 → 내보내기 → Android에 두 경로를 넣는다. 디버그 서명 열쇠는 Godot가 만든다.
4. 프로젝트 → 내보내기 → 추가 → Android.
   - 패키지 이름: 예) `com.chongseong.sentencebattle`
   - 권한: **Internet** 켜기(검 새길 때 API를 부름)
   - 서명 열쇠·비밀번호는 git에 올리지 않는다(.gitignore에 `*.keystore`, `*.jks`).

## 폰에 올리기
1. 폰: 설정 → 휴대전화 정보 → 소프트웨어 정보 → 빌드번호 7번 눌러 개발자 옵션 → **USB 디버깅** 켜기.
2. USB로 잇고 폰에서 허용.
3. Godot 오른쪽 위 **원클릭 배포(안드로이드 아이콘)** → 폰에 깔리고 바로 켜진다.
   (또는 내보내기 → 프로젝트 내보내기 → `.apk` 만든 뒤 `adb install 문장전투.apk`)

## API 키 넣기 (선택: 없으면 기본 검 + "키 없음")
키는 앱·git에 넣지 않는다. 디버그 판에서만 폰 안쪽 저장소에 직접 둔다(`user://` = `/data/data/<패키지>/files/`):

```sh
printf '%s' "키" > api_key.txt          # 이 파일은 .gitignore에 있다
adb push api_key.txt /data/local/tmp/api_key.txt
adb shell run-as com.chongseong.sentencebattle cp /data/local/tmp/api_key.txt files/api_key.txt
adb shell rm /data/local/tmp/api_key.txt
rm api_key.txt
```

PC에서 시험할 때는 `user://` 폴더(편집기 → 프로젝트 → 사용자 데이터 폴더 열기)에 `api_key.txt`를 둔다.
배포판에는 키를 넣지 않고 작은 서버를 거친다(README 4).

## 테스트
```sh
godot --headless --path . --import          # 처음 한 번(클래스 목록 만들기)
godot --headless --path . -s res://tests/run_all.gd
```
