"
I am one piece of version-specific GT code: my kind (#patchPragma #versionPackage #baselinePatch #versionBranch), the method key or package I am, the Pharo versions I name, and the method keys I explain.
"
Class {
	#name : #GtPharoUpgradeVersionCodeItem,
	#superclass : #Object,
	#instVars : [
		'kind',
		'subject',
		'versions',
		'linkedKeys'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeVersionCodeItem class >> kind: aKind subject: aKeyOrPackageName versions: aString linkedKeys: someKeys [
	^ self new
		setKind: aKind
		subject: aKeyOrPackageName
		versions: aString
		linkedKeys: someKeys
]

{ #category : #accessing }
GtPharoUpgradeVersionCodeItem >> kind [
	^ kind
]

{ #category : #accessing }
GtPharoUpgradeVersionCodeItem >> linkedKeys [
	^ linkedKeys
]

{ #category : #printing }
GtPharoUpgradeVersionCodeItem >> printOn: aStream [
	aStream
		nextPutAll: kind;
		nextPutAll: ' ';
		nextPutAll: subject asString;
		nextPutAll: ' (';
		nextPutAll: versions;
		nextPutAll: ')'
]

{ #category : #initialization }
GtPharoUpgradeVersionCodeItem >> setKind: aKind subject: aKeyOrPackageName versions: aString linkedKeys: someKeys [
	kind := aKind.
	subject := aKeyOrPackageName.
	versions := aString.
	linkedKeys := someKeys asArray
]

{ #category : #accessing }
GtPharoUpgradeVersionCodeItem >> subject [
	^ subject
]

{ #category : #accessing }
GtPharoUpgradeVersionCodeItem >> versions [
	^ versions
]
