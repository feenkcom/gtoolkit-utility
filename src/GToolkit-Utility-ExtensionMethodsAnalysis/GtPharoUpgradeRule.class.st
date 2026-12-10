"
I am an impact rule: I test one row of the key table and answer the impacts I find on it. Subclasses give the risk and the test; the analyzer lists the rules it applies (GtPharoUpgradeImpactAnalyzer>>#defaultRuleClasses).
"
Class {
	#name : #GtPharoUpgradeRule,
	#superclass : #Object,
	#instVars : [
		'analyzer'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeRule class >> analyzer: anAnalyzer [
	^ self new setAnalyzer: anAnalyzer
]

{ #category : #impacts }
GtPharoUpgradeRule >> impactOn: aRow rule: aRuleName reason: aString [
	^ self
		impactOn: aRow
		rule: aRuleName
		related: nil
		reason: aString
]

{ #category : #impacts }
GtPharoUpgradeRule >> impactOn: aRow rule: aRuleName related: aKeyOrNil reason: aString [
	^ GtPharoUpgradeImpact new
		risk: self risk;
		ruleName: aRuleName;
		row: aRow;
		relatedKey: aKeyOrNil;
		reason: aString;
		yourself
]

{ #category : #testing }
GtPharoUpgradeRule >> impactsOn: aRow [
	^ self subclassResponsibility
]

{ #category : #impacts }
GtPharoUpgradeRule >> impactsOn: aRow rule: aRuleName relatedTo: someKeys reason: aString [
	^ someKeys asArray
		collect: [ :each | 
			self
				impactOn: aRow
				rule: aRuleName
				related: each
				reason: aString ]
]

{ #category : #testing }
GtPharoUpgradeRule >> isInReplacedPackage: aRow [
	^ self table isInReplacedPackage: aRow
]

{ #category : #printing }
GtPharoUpgradeRule >> printOn: aStream [
	aStream nextPutAll: self risk
]

{ #category : #accessing }
GtPharoUpgradeRule >> replacedPackageOf: aRow [
	^ aRow basePackageNames
		detect: [ :each | self table origin isReplacedPackage: each ]
		ifNone: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeRule >> risk [
	^ self subclassResponsibility
]

{ #category : #initialization }
GtPharoUpgradeRule >> setAnalyzer: anAnalyzer [
	analyzer := anAnalyzer
]

{ #category : #accessing }
GtPharoUpgradeRule >> table [
	^ analyzer table
]
