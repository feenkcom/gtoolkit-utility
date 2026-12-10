"
I am one rename candidate: a class new in the new base that may be what a removed class became, with the Jaccard score of their selectors.
"
Class {
	#name : #GtPharoUpgradeRenameCandidate,
	#superclass : #Object,
	#instVars : [
		'removedName',
		'candidateName',
		'score'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeRenameCandidate class >> removedName: aClassName candidateName: anotherClassName score: aNumber [
	^ self new
		setRemovedName: aClassName
		candidateName: anotherClassName
		score: aNumber
]

{ #category : #accessing }
GtPharoUpgradeRenameCandidate >> candidateName [
	^ candidateName
]

{ #category : #printing }
GtPharoUpgradeRenameCandidate >> printOn: aStream [
	aStream
		nextPutAll: candidateName;
		nextPutAll: ' (';
		nextPutAll: (score printShowingDecimalPlaces: 2);
		nextPut: $)
]

{ #category : #accessing }
GtPharoUpgradeRenameCandidate >> removedName [
	^ removedName
]

{ #category : #accessing }
GtPharoUpgradeRenameCandidate >> score [
	^ score
]

{ #category : #initialization }
GtPharoUpgradeRenameCandidate >> setRemovedName: aClassName candidateName: anotherClassName score: aNumber [
	removedName := aClassName.
	candidateName := anotherClassName.
	score := aNumber
]
