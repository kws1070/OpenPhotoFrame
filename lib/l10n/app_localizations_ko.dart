// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get settings => '설정';

  @override
  String get sectionSlideshow => '슬라이드쇼';

  @override
  String get slideDuration => '슬라이드 전환 시간';

  @override
  String get transitionDuration => '전환 효과 시간';

  @override
  String get blurBorders => '테두리 흐림 효과';

  @override
  String get blurBordersSubtitle => '이미지를 화면 크기에 맞게 확장';

  @override
  String get unitMinutes => '분';

  @override
  String get unitSeconds => '초';

  @override
  String get sectionClock => '시계';

  @override
  String get showClock => '시계 표시';

  @override
  String get showClockSubtitle => '슬라이드쇼에 시간 표시';

  @override
  String get size => '크기';

  @override
  String get position => '위치';

  @override
  String get sectionPhotoInfo => '사진 정보';

  @override
  String get showPhotoInfo => '사진 정보 표시';

  @override
  String get showPhotoInfoSubtitle => '슬라이드쇼에 날짜와 위치 표시';

  @override
  String get useScriptFont => '필기체 폰트 사용';

  @override
  String get useScriptFontSubtitle => '메타데이터를 우아한 손글씨 스타일로 표시';

  @override
  String get resolveLocationNames => '위치 이름 변환';

  @override
  String get resolveLocationNamesSubtitle =>
      'OpenStreetMap을 사용해 좌표 대신 지명 표시';

  @override
  String get nominatimHint =>
      'Nominatim(OpenStreetMap)을 사용합니다. API 키가 필요 없습니다.';

  @override
  String get sectionPhotoSource => '사진 소스';

  @override
  String get appFolder => '앱 폴더';

  @override
  String get appFolderSubtitle => '앱 폴더에 저장된 사진';

  @override
  String get appFolderWarning =>
      '이 폴더에 사진을 복사하세요. 앱을 삭제하면 함께 삭제됩니다.';

  @override
  String get devicePhotos => '기기 사진';

  @override
  String get devicePhotosSubtitle => '기기에 있는 사진 표시';

  @override
  String get localFolder => '로컬 폴더';

  @override
  String get localFolderSubtitle => '로컬 폴더의 사진 사용';

  @override
  String get nextcloud => 'Nextcloud';

  @override
  String get nextcloudSubtitle => 'Nextcloud 공유 링크에서 동기화';

  @override
  String get loading => '로딩 중...';

  @override
  String get loadingAlbums => '앨범 불러오는 중...';

  @override
  String get tapToLoadAlbums => '탭하여 기기 사진 앨범 불러오기';

  @override
  String get load => '불러오기';

  @override
  String get photoAlbum => '사진 앨범';

  @override
  String get allPhotos => '모든 사진';

  @override
  String get refreshAlbums => '앨범 새로고침';

  @override
  String get change => '변경';

  @override
  String get reset => '초기화';

  @override
  String get photoPermissionDenied => '사진 권한이 거부되었습니다';

  @override
  String errorLoadingAlbums(String error) {
    return '앨범을 불러오는 중 오류: $error';
  }

  @override
  String failedToPickFolder(String error) {
    return '폴더 선택 실패: $error';
  }

  @override
  String get selectPhotoFolder => '사진 폴더 선택';

  @override
  String get nextcloudPublicShareUrl => 'Nextcloud 공개 공유 URL';

  @override
  String get nextcloudUrlHint => 'https://cloud.example.com/s/abc123';

  @override
  String get webdavAuthPublicShare => '공개 공유';

  @override
  String get webdavAuthLogin => 'WebDAV 로그인';

  @override
  String get webdavUrlLabel => 'WebDAV URL';

  @override
  String get webdavUrlHint =>
      'https://cloud.example.com/remote.php/dav/files/user/';

  @override
  String get webdavUsername => '사용자 이름';

  @override
  String get webdavPassword => '비밀번호';

  @override
  String get webdavAllowInvalidCertificate => '유효하지 않은 인증서 허용';

  @override
  String get webdavAllowInvalidCertificateWarning =>
      '보안 취약: 신뢰할 수 있는 네트워크의 자체 서명 인증서에만 사용하세요.';

  @override
  String get testConnection => '연결 테스트';

  @override
  String get testing => '테스트 중...';

  @override
  String get connectionSuccessful => '연결 성공!';

  @override
  String get syncAllNextcloudFolders => '모든 폴더';

  @override
  String get syncAllNextcloudFoldersSubtitle =>
      '공유 루트와 모든 하위 폴더의 이미지 동기화';

  @override
  String get syncSelectedNextcloudFolders => '선택한 폴더';

  @override
  String get syncSelectedNextcloudFoldersSubtitle =>
      '직접 이미지를 사용할 폴더를 선택하세요';

  @override
  String get loadNextcloudFolders => '폴더 불러오기';

  @override
  String get loadingNextcloudFolders => '폴더 불러오는 중...';

  @override
  String get nextcloudFolderSelectionHint =>
      '포함할 공유 루트와 하위 폴더를 선택하세요.';

  @override
  String get nextcloudShareRoot => '공유 루트';

  @override
  String get nextcloudShareRootSubtitle => '공유 루트 폴더에 바로 있는 이미지';

  @override
  String nextcloudFolderPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사진 $count장',
      one: '사진 1장',
    );
    return '$_temp0';
  }

  @override
  String nextcloudFoldersLoadError(String error) {
    return '폴더를 불러오는 중 오류: $error';
  }

  @override
  String get autoSyncInterval => '자동 동기화 간격';

  @override
  String get disabled => '사용 안 함';

  @override
  String get deleteOrphanedFiles => '고아 파일 삭제';

  @override
  String get deleteOrphanedFilesSubtitle => '서버에 더 이상 없는 로컬 파일 삭제';

  @override
  String get syncNow => '지금 동기화';

  @override
  String get syncing => '동기화 중...';

  @override
  String get syncCompletedSuccessfully => '동기화가 성공적으로 완료되었습니다!';

  @override
  String get syncCancelled => '동기화가 취소되었습니다.';

  @override
  String syncError(String error) {
    return '오류: $error';
  }

  @override
  String get nextcloudErrorInvalidShareLink =>
      'Nextcloud 공유 링크가 더 이상 유효하지 않습니다.';

  @override
  String get nextcloudErrorShareInaccessible =>
      'Nextcloud 공유에 더 이상 접근할 수 없습니다.';

  @override
  String get nextcloudErrorConnectionTimeout =>
      'Nextcloud 연결 시간이 초과되었습니다.';

  @override
  String get nextcloudErrorConnectionFailed =>
      'Nextcloud에 연결할 수 없습니다. 인터넷 연결과 공유 링크를 확인하세요.';

  @override
  String get nextcloudErrorDownloadStalled =>
      '15분 동안 데이터를 받지 못해 다운로드가 시간 초과되었습니다.';

  @override
  String get nextcloudErrorInvalidUrlEmpty => 'URL이 비어 있습니다.';

  @override
  String get nextcloudErrorInvalidUrlScheme =>
      'URL 형식이 잘못되었습니다. http 또는 https를 사용하세요.';

  @override
  String get nextcloudErrorInvalidUrlNoHost => 'URL이 잘못되었습니다. 호스트가 없습니다.';

  @override
  String nextcloudErrorInvalidUrlFormat(String error) {
    return '잘못된 URL 형식: $error';
  }

  @override
  String nextcloudErrorUnknown(String error) {
    return 'Nextcloud 동기화 실패: $error';
  }

  @override
  String get neverSynced => '동기화한 적 없음';

  @override
  String get lastSyncJustNow => '마지막 동기화: 방금 전';

  @override
  String lastSyncMinutesAgo(int minutes) {
    return '마지막 동기화: $minutes분 전';
  }

  @override
  String lastSyncHoursAgo(int hours) {
    return '마지막 동기화: $hours시간 전';
  }

  @override
  String lastSyncDate(String date) {
    return '마지막 동기화: $date';
  }

  @override
  String get sectionDisplaySchedule => '화면 일정';

  @override
  String get dayNightSchedule => '주/야간 일정';

  @override
  String get dayNightScheduleSubtitle => '밤에 화면 끄기';

  @override
  String get dayStartsAt => '낮 시작 시간';

  @override
  String get nightStartsAt => '밤 시작 시간';

  @override
  String get differentNightTimeOnFridaysAndSaturdays =>
      '금요일과 토요일에 다른 밤 시간 사용';

  @override
  String get differentNightTimeFridaysAndSaturdays =>
      '금요일/토요일 밤 시작 시간';

  @override
  String get nativeScreenOff => '완전 화면 끄기';

  @override
  String get nativeScreenOffEnabledSubtitle =>
      '기기 관리자 권한으로 화면을 완전히 끕니다';

  @override
  String get nativeScreenOffDisabledSubtitle => '기기 관리자 권한이 필요합니다';

  @override
  String get deviceAdminExplanation =>
      '화면을 완전히 끄려면 기기 관리자 권한이 필요합니다. 권한이 없으면 화면이 어둡게만 됩니다.';

  @override
  String get grantDeviceAdmin => '기기 관리자 권한 부여';

  @override
  String get deviceAdminEnabled => '기기 관리자 활성화됨 - 화면이 완전히 꺼집니다';

  @override
  String get screenLockWarning =>
      '중요: 자동으로 깨어나려면 화면 잠금(PIN/패턴/비밀번호)을 해제해야 합니다. 설정 → 보안 → 화면 잠금 → 없음으로 이동하세요.';

  @override
  String get deviceAdminActive => '기기 관리자 활성 상태';

  @override
  String get deviceAdminUninstallWarning =>
      '이 앱을 삭제하려면 먼저 안드로이드 설정에서 기기 관리자 권한을 해제해야 합니다.';

  @override
  String get openDeviceAdminSettings => '기기 관리자 설정 열기';

  @override
  String get sectionAndroid => '안드로이드';

  @override
  String get startOnBoot => '부팅 시 시작';

  @override
  String get startOnBootSubtitle => '기기가 부팅되면 자동으로 앱 시작';

  @override
  String get keepAppRunning => '앱 계속 실행';

  @override
  String get keepAppRunningSubtitle => '메모리 부족 시 앱이 중단되지 않도록 방지';

  @override
  String get notificationPermissionRequired =>
      "'앱 계속 실행'을 위해 알림 권한이 필요합니다";

  @override
  String get autoUpdateTitle => '자동 업데이트';

  @override
  String get autoUpdateSubtitle => 'GitHub에서 새 버전을 확인하고 설치합니다';

  @override
  String get autoUpdateFdroidNote =>
      'GitHub에서 설치한 경우에만 해당합니다. F-Droid로 설치했다면 이 기능을 끄고 F-Droid를 통해 업데이트하세요.';

  @override
  String get autoUpdateSilentTitle => '확인 없이 설치';

  @override
  String get autoUpdateSilentSubtitle =>
      '기기 소유자(Device Owner)가 감지되어 업데이트를 백그라운드에서 조용히 설치할 수 있습니다.';

  @override
  String get autoUpdatePromptNote => '업데이트가 있으면 설치 전에 확인을 요청합니다.';

  @override
  String get autoUpdateCheckNow => '지금 확인';

  @override
  String get autoUpdateUpToDate => '최신 버전입니다.';

  @override
  String autoUpdateCurrentVersion(String version) {
    return '현재 버전: $version';
  }

  @override
  String get whatsNewTitle => '업데이트 적용됨';

  @override
  String whatsNewMessage(String version) {
    return '버전 $version(으)로 업데이트되었습니다.';
  }

  @override
  String get whatsNewNoChangelog => '이번 업데이트에 대한 변경 내용이 제공되지 않았습니다.';

  @override
  String get whatsNewClose => '확인';

  @override
  String get updateAvailableTitle => '업데이트 가능';

  @override
  String updateAvailableMessage(String version) {
    return '버전 $version을(를) 사용할 수 있습니다. 지금 다운로드하여 설치하시겠습니까?';
  }

  @override
  String get updateDownloading => '다운로드 중…';

  @override
  String get updateSkip => '건너뛰기';

  @override
  String get updateDownloadInstall => '다운로드 및 설치';

  @override
  String get keepAliveDialogTitle => '앱 계속 실행';

  @override
  String get keepAliveWhatDoes => '이 기능은 무엇을 하나요?';

  @override
  String get keepAliveWhatDoesExplanation =>
      '이 기능은 기기 메모리가 부족해도 포토 프레임 앱이 계속 실행되도록 유지합니다.';

  @override
  String get keepAliveWhyNeed => '왜 필요한가요?';

  @override
  String get keepAliveWhyNeedExplanation =>
      'RAM이 적은 오래된 기기에서는 안드로이드가 메모리를 확보하기 위해 앱을 종료할 수 있습니다. 이 기능은 앱을 포그라운드 서비스로 실행해 이를 방지합니다.';

  @override
  String get keepAliveWhatHappens => '어떤 일이 일어나나요?';

  @override
  String get keepAliveWhatHappensExplanation =>
      '• 상태 표시줄에 작은 알림이 표시됩니다\n• 안드로이드가 앱을 종료할 가능성이 줄어듭니다\n• 안드로이드 13 이상에서는 알림 권한을 허용해야 합니다';

  @override
  String get keepAliveDisableAnytime => '설정에서 언제든지 이 기능을 끌 수 있습니다.';

  @override
  String get cancel => '취소';

  @override
  String get enable => '사용';

  @override
  String get about => '정보';

  @override
  String aboutSubtitle(String version) {
    return 'Open Photo Frame v$version';
  }

  @override
  String get noPhotosFound => '사진을 찾을 수 없습니다';

  @override
  String get tapCenterToOpenSettings => '화면 중앙을 탭하여 설정 열기';

  @override
  String get screenOrientation => '화면 방향';

  @override
  String get screenOrientationAuto => '자동 (센서)';

  @override
  String get screenOrientationPortraitUp => '세로';

  @override
  String get screenOrientationPortraitDown => '세로 (뒤집힘)';

  @override
  String get screenOrientationLandscapeLeft => '가로 (왼쪽)';

  @override
  String get screenOrientationLandscapeRight => '가로 (오른쪽)';
}
