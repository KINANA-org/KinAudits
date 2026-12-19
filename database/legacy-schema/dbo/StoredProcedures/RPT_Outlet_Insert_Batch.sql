

CREATE PROCEDURE [dbo].[RPT_Outlet_Insert_Batch]
	@chainId bigint,
	@outletName nvarchar(255),
	@outletNameEN varchar(255),
	@outletAddress nvarchar(255),
	@outletTypeId bigint,
	@creatorUserId nvarchar(128),
	@outletTelNo nvarchar(255),
	@outletFax nvarchar(255),
	@contactPerson nvarchar(255),
	@contactTelNo nvarchar(255),
	@contactEmail nvarchar(255),
	@districtId bigint,
	@grade nvarchar(20),
	@isActive bit,
	@remarks nvarchar(255),
	@creationDate datetime,
	@outletId bigint OUTPUT
AS

SET NOCOUNT ON

INSERT INTO [dbo].[outlets] (
	[chainId],
	[outletName],
	[outletNameEN],
	[outletAddress],
	[outletTypeId],
	[creatorUserId],
	[outletTelNo],
	[outletFax],
	[contactPerson],
	[contactTelNo],
	[contactEmail],
	[districtId],
	[grade],
	[isActive],
	[remarks],
	[creationDate]
) VALUES (
	@chainId,
	@outletName,
	@outletNameEN,
	@outletAddress,
	@outletTypeId,
	@creatorUserId,
	@outletTelNo,
	@outletFax,
	@contactPerson,
	@contactTelNo,
	@contactEmail,
	@districtId,
	@grade,
	@isActive,
	@remarks,
	@creationDate
)

SET @outletId = SCOPE_IDENTITY()

--endregion

GO

