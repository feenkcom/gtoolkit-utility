"
I tell the origin of a package: #gtAuthored, #fork or #pharo. Rule: a package of a GT project repository is a fork when the repository owner is not feenkcom, when the repository is in forkRepositoryNames (zinc, zodiac, magritte, beacon-st, stamp, ...), or when the package also exists in the old base (a replaced package); otherwise it is GT-authored. A package outside the GT projects is #pharo when the old base has it, and GT-authored when it does not (BaselineOf*, GToolkit-Pharo12Stubs, Pharo-Compatibility). Override the list with forkRepositoryNames:.
"
Class {
	#name : #GtPharoUpgradeOrigin,
	#superclass : #Object,
	#instVars : [
		'repositoryByPackage',
		'oldBasePackages',
		'forkRepositoryNames',
		'gtOwnerName'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeOrigin class >> forGToolkit [
	| result |
	result := Dictionary new.
	BaselineOfGToolkit fullBaselineProject withAllRepositories
		do: [ :aRepository | 
			aRepository containedPackages
				do: [ :aPackage | result at: aPackage name asSymbol put: (self repositoryNameOf: aRepository) ] ].
	BaselineOfGToolkit fullBaselineProject withAllChildProjects
		do: [ :aProject | 
			result
				at: aProject baselineClass package name asSymbol
				ifAbsentPut: [ self repositoryNameOf: aProject repository ] ].
	^ self new repositoryByPackage: result
]

{ #category : #'instance creation' }
GtPharoUpgradeOrigin class >> repositoryByPackage: aDictionary [
	^ self new repositoryByPackage: aDictionary
]

{ #category : #'instance creation' }
GtPharoUpgradeOrigin class >> repositoryNameOf: aRepository [
	^ aRepository ownerName asString , '/' , aRepository projectName asString
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> defaultForkRepositoryNames [
	^ #('DeepTraverser' 'Grease' 'JSONWebToken' 'MethodProxies' 'OpenSSL-Pharo' 'Pharo-Chrome' 'XML-XMLParser' 'XML-XMLWriter' 'XML-XPath' 'beacon-st' 'famix3' 'iceberg-git-cli' 'magritte' 'msgpack-smalltalk' 'petitparser2' 'pharo-unicode' 'stamp' 'zinc' 'zodiac')
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> forkRepositoryNames [
	^ forkRepositoryNames
		ifNil: [ forkRepositoryNames := self defaultForkRepositoryNames asSet ]
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> forkRepositoryNames: aCollection [
	forkRepositoryNames := aCollection asSet
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> gtOwnerName [
	^ gtOwnerName ifNil: [ 'feenkcom' ]
]

{ #category : #views }
GtPharoUpgradeOrigin >> gtRepositoriesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Repositories';
		priority: 1;
		question: 'Which GT baseline repositories are GT-authored, which are forks?';
		items: [ repositoryByPackage values asSet asArray sort
				collect: [ :each | 
					each
						-> ((self isForkRepository: each) ifTrue: [ #fork ] ifFalse: [ #gtAuthored ]) ] ];
		column: 'Repository' text: [ :each | each key ];
		column: 'Origin'
			text: [ :each | each value ]
			width: 120
]

{ #category : #views }
GtPharoUpgradeOrigin >> gtRuleFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Rule';
		priority: 2;
		question: 'How is the origin of a package decided?';
		items: [ {('Package in a GT baseline repository listed as a fork (forkRepositoryNames:), or owned by someone else than '
					, self gtOwnerName) -> #fork.
				'Package in a GT baseline repository that also exists in the old base'
					-> #fork.
				'Package in any other GT baseline repository' -> #gtAuthored.
				'Package outside the GT baseline, absent from the old base (BaselineOf*, stubs, ...)'
					-> #gtAuthored.
				'Package of the old base, not in the GT baseline' -> #pharo.
				'Fork repositories' -> (', ' join: self forkRepositoryNames asArray sort)} ];
		column: 'Case' text: [ :each | each key ];
		column: 'Origin'
			text: [ :each | each value ]
			width: 120
]

{ #category : #testing }
GtPharoUpgradeOrigin >> isForkRepository: aRepositoryName [
	| parts |
	parts := aRepositoryName splitOn: '/'.
	^ parts first ~= self gtOwnerName
		or: [ self forkRepositoryNames includes: parts last ]
]

{ #category : #testing }
GtPharoUpgradeOrigin >> isGtPackage: aPackageName [
	^ (self originOf: aPackageName) ~= #pharo
]

{ #category : #testing }
GtPharoUpgradeOrigin >> isInOldBase: aPackageName [
	^ oldBasePackages notNil
		and: [ oldBasePackages includes: aPackageName asSymbol ]
]

{ #category : #testing }
GtPharoUpgradeOrigin >> isReplacedPackage: aPackageName [
	^ (self repositoryOf: aPackageName) notNil
		and: [ self isInOldBase: aPackageName ]
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> oldBasePackages: aCollection [
	oldBasePackages := aCollection asSet
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> originOf: aPackageName [
	^ (self repositoryOf: aPackageName)
		ifNil: [ (self isInOldBase: aPackageName) ifTrue: [ #pharo ] ifFalse: [ #gtAuthored ] ]
		ifNotNil: [ :aRepositoryName | 
			((self isForkRepository: aRepositoryName) or: [ self isInOldBase: aPackageName ])
				ifTrue: [ #fork ]
				ifFalse: [ #gtAuthored ] ]
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> repositoryByPackage [
	^ repositoryByPackage
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> repositoryByPackage: aDictionary [
	repositoryByPackage := Dictionary new.
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | repositoryByPackage at: aKey asSymbol put: aValue ]
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> repositoryDescriptionOf: aPackageName [
	^ (self repositoryOf: aPackageName)
		ifNil: [ (self isInOldBase: aPackageName)
				ifTrue: [ 'pharo-project/pharo (changed in place by GT, e.g. load-patches.st)' ]
				ifFalse: [ 'not in the GT baseline (loaded by GT outside it)' ] ]
]

{ #category : #accessing }
GtPharoUpgradeOrigin >> repositoryOf: aPackageName [
	^ repositoryByPackage at: aPackageName asSymbol ifAbsent: [ nil ]
]
