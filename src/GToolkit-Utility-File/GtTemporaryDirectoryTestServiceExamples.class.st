Class {
	#name : #GtTemporaryDirectoryTestServiceExamples,
	#superclass : #Object,
	#category : #'GToolkit-Utility-File'
}

{ #category : #examples }
GtTemporaryDirectoryTestServiceExamples >> defaultEnvironmentKeepsDirectory [
	<gtExample>
	| aDirectory aReference |
	DefaultExecutionEnvironment
		beActiveDuring: [ aDirectory := GtTemporaryDirectory new.
			aReference := aDirectory reference ].
	self assert: aReference exists.
	aDirectory finalize.
	self assert: aReference exists not.
	^ aDirectory
]

{ #category : #examples }
GtTemporaryDirectoryTestServiceExamples >> managedRunRemovesDirectory [
	<gtExample>
	| aTestEnvironment aDirectory aReference aService |
	aTestEnvironment := TestExecutionEnvironment new.
	DefaultExecutionEnvironment
		beActiveDuring: [ aTestEnvironment
				beActiveDuring: [ aService := aTestEnvironment findService: GtTemporaryDirectoryTestService.
					aDirectory := GtTemporaryDirectory new.
					aReference := aDirectory reference.
					self assert: aService isEnabled.
					self assert: (aService directories includes: aDirectory).
					self assert: aReference exists.
					aTestEnvironment cleanUpAfterTest ] ].
	self assert: aReference exists not.
	self assert: aService directories isEmpty.
	^ aDirectory
]

{ #category : #examples }
GtTemporaryDirectoryTestServiceExamples >> unmanagedRunKeepsDirectory [
	<gtExample>
	| aTestEnvironment aDirectory aReference aService |
	aTestEnvironment := TestExecutionEnvironment new.
	DefaultExecutionEnvironment
		beActiveDuring: [ aTestEnvironment
				beActiveDuring: [ aTestEnvironment disableServicesForUnmanagedExampleRun.
					aService := aTestEnvironment findService: GtTemporaryDirectoryTestService.
					aDirectory := GtTemporaryDirectory new.
					aReference := aDirectory reference.
					self assert: aService isEnabled not.
					self assert: aService directories isEmpty.
					aTestEnvironment cleanUpAfterTest ] ].
	self assert: aReference exists.
	aDirectory finalize.
	self assert: aReference exists not.
	^ aDirectory
]
