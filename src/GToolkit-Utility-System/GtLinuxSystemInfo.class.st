Class {
	#name : #GtLinuxSystemInfo,
	#superclass : #GtOsSystemInfo,
	#category : #'GToolkit-Utility-System'
}

{ #category : #accessing }
GtLinuxSystemInfo class >> platformName [

	^ 'unix'
]

{ #category : #'cpu info' }
GtLinuxSystemInfo >> availableMemory [
	"Answer the available RAM of the host"

	^ (self colonSeparatedGet: 'MemAvailable' fromFile: '/proc/meminfo') asNumber * 1024
]

{ #category : #'process info' }
GtLinuxSystemInfo >> currentProcessId [

	^ LibC uniqueInstance currentProcessId
]

{ #category : #'cpu info' }
GtLinuxSystemInfo >> freeMemory [
	"Answer the free RAM of the host"

	^ (self colonSeparatedGet: 'MemFree' fromFile: '/proc/meminfo') asNumber * 1024
]

{ #category : #'cpu info' }
GtLinuxSystemInfo >> numberOfCores [
	"Answer the number of cores on the host"
	
	^ self numberOfCoresFromCpuInfo: '/proc/cpuinfo'
]

{ #category : #'cpu info' }
GtLinuxSystemInfo >> numberOfCoresFromCpuInfo: aFileReference [
	| coreField processorCount |
	
	^ [ coreField := [ self colonSeparatedGet: 'cpu cores' fromFile: aFileReference ]
			on: KeyNotFound
			do: [ :anError | '' ].
	(coreField notEmpty and: [ coreField allSatisfy: #isDigit ])
		ifTrue: [ | coreCount |
			coreCount := coreField asNumber.
			coreCount > 0 ifTrue: [ ^ coreCount ] ].
	processorCount := aFileReference asFileReference contents lines
			count: [ :line | (line includes: $:) and: [ (line copyUpTo: $:) trimBoth = 'processor' ] ].
	processorCount max: 1 ] on: FileDoesNotExistException do: [ :anError | 1 ]
]

{ #category : #'cpu info' }
GtLinuxSystemInfo >> physicalMemory [
	"Answer the RAM capacity of the host in bytes"

	^ (self colonSeparatedGet: 'MemTotal' fromFile: '/proc/meminfo') asNumber * 1024
]

{ #category : #'as yet unclassified' }
GtLinuxSystemInfo >> userName [

	^ OSEnvironment current 
		at: 'USERNAME'
		ifAbsent: [ nil ]
]
