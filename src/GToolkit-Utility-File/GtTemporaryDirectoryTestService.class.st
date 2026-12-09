"
I remove {{gtClass:GtTemporaryDirectory}} instances created during managed test and example runs. {{gtMethod:GtTemporaryDirectoryTestService>>#cleanUpAfterTest}} finalizes registered directories. Unmanaged runs leave them available for exploration. See {{gtClass:GtTemporaryDirectoryTestServiceExamples}}.
"
Class {
	#name : #GtTemporaryDirectoryTestService,
	#superclass : #TestExecutionService,
	#instVars : [
		'directories',
		'mutex'
	],
	#category : #'GToolkit-Utility-File'
}

{ #category : #running }
GtTemporaryDirectoryTestService >> cleanUpAfterTest [
	| someDirectories |
	super cleanUpAfterTest.
	someDirectories := mutex
			critical: [ | aCollection |
				aCollection := directories.
				directories := OrderedCollection new.
				aCollection ].
	someDirectories do: [ :each | each finalize ]
]

{ #category : #accessing }
GtTemporaryDirectoryTestService >> directories [
	^ mutex critical: [ directories copy ]
]

{ #category : #initialization }
GtTemporaryDirectoryTestService >> initialize [
	super initialize.
	mutex := Mutex new.
	directories := OrderedCollection new
]

{ #category : #registering }
GtTemporaryDirectoryTestService >> register: aTemporaryDirectory [
	self isEnabled ifFalse: [ ^ self ].
	mutex critical: [ directories add: aTemporaryDirectory ]
]
