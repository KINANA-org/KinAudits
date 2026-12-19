
CREATE PROCEDURE [dbo].[NewInsertCommand]
(
	@districtName nvarchar(255),
	@districtNameEN varchar(255),
	@regionId bigint,
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
INSERT INTO [districts] ([districtName], [districtNameEN], [regionId], [isActive], [remarks]) VALUES (@districtName, @districtNameEN, @regionId, @isActive, @remarks);
	
SELECT districtId, districtName, districtNameEN, regionId, isActive, remarks FROM districts WHERE (districtId = SCOPE_IDENTITY())

GO

